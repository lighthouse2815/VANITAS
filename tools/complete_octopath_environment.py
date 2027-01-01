"""Prepare remaining local-map layers for the approved Godot districts."""

import argparse
import ast
from collections import defaultdict
import json
from pathlib import Path
import re

from prepare_octopath_map import ROOT, read_document, value
from octopath_environment_particles import convert as convert_particles


def walk(node):
    yield node
    for child in node.values() if isinstance(node, dict) else node if isinstance(node, list) else []:
        yield from walk(child)


def prepare(args):
    output = args.output.resolve()
    if output.exists() or not output.is_relative_to(ROOT / "art_source/proposals"):
        raise ValueError("Choose a new proposal directory")
    output.mkdir(parents=True)
    (output / ".gdignore").touch()
    helper = ROOT / "tools/octopath_metadata/bin/Debug/net10.0/metadata.dll"
    parser = ROOT / "tools/import_octopath_library.py"
    definitions = ast.Module(body=[n for n in ast.parse(parser.read_text()).body if isinstance(n, ast.FunctionDef)
                                  and n.name in {"resolve", "native_path", "parameter_blocks", "properties"}], type_ignores=[])
    paths = defaultdict(list)
    for path in args.export_dir.rglob("*.mat"):
        paths[path.stem].append(path)
    native = {"re": re, "SOURCE": args.export_dir, "RECOVER_MODELS": True, "materials": paths}
    exec(compile(definitions, str(parser), "exec"), native)
    documents = {}

    def document(path):
        if path not in documents:
            documents[path] = read_document(args.content_dir / (path.removeprefix("/Game/") + ".uasset"), helper)
        return documents[path]

    def texture(reference):
        relative = native["native_path"](reference, ".png").relative_to(args.export_dir)
        path = ROOT / "assets/octopath" / relative
        if not path.is_file():
            raise ValueError("Missing provided texture: " + str(relative))
        return "res://" + path.relative_to(ROOT).as_posix()

    report = {}
    maps = {"canalbrine": "Twn_Sea_1_1_A", "clockbank": "Twn_Cty_2_1_B", "timberain": "Twn_Fst_3_1_B"}
    for name, source_name in maps.items():
        runtime = json.loads((ROOT / f"assets/data/city_{name}.json").read_text())
        result = json.loads((ROOT / f"art_source/proposals/{name}-all-components-v1/map.json").read_text())
        result["landscape_scene"] = runtime["landscape_scene"]
        main_components = json.loads((ROOT / f"art_source/proposals/{name}-all-components-v1/scene-components.json").read_text())
        art_dir = ROOT / f"art_source/proposals/{name}-all-components-art-v1"
        art = json.loads((art_dir / "map.json").read_text())
        art_components = json.loads((art_dir / "scene-components.json").read_text())
        offset = max(map(int, result["nodes"])) + 1
        for node, spec in art["nodes"].items():
            result["nodes"][str(int(node) + offset)] = {**spec, "parent": int(spec["parent"]) + offset if spec["parent"] else 0}
        art_models = []
        for entry in art["models"]:
            # Event gate alternatives coexist in the source package. Keep the open road.
            if entry["model"].endswith("Factory_B_Outdoor_Gate_D_Close.gltf"):
                continue
            art_models.append({**entry, "node": int(entry["node"]) + offset, "sublevel": "Art"})
        result["models"].extend(art_models)
        for key, material in art["materials"].items():
            result["materials"].setdefault(key, material)
        result.setdefault("lights", []).extend({**lamp, "node": int(lamp["node"]) + offset} for lamp in art.get("lights", []))
        components = main_components + [{**entry, "node": int(entry["node"]) + offset} for entry in art_components]
        decals = []
        for entry in components:
            if entry["kind"] != "DecalComponent":
                continue
            props = entry["properties"]
            if props.get("bVisible") is False or props.get("bHiddenInGame") is True:
                continue
            material = props.get("DecalMaterial")
            if not isinstance(material, str):
                raise ValueError(f"Unresolved decal {name}:{entry['node']}")
            spec = {"node": entry["node"], "source": material,
                    "size": props.get("DecalSize", {"X": 128, "Y": 256, "Z": 256}),
                    "phase": -1 if "Night" in entry["name"] else 1 if "Noon" in entry["name"] else 0}
            while "X" not in spec["size"] and len(spec["size"]) == 1:
                spec["size"] = next(iter(spec["size"].values()))
            if material in {"/Game/Environment/Lighting/Decal/Material/M_ShadowDecal", "/Game/Environment/Lighting/Decal/Material/M_ShadowDecal_Poison"}:
                spec["shadow"] = True
            else:
                data = native["properties"](args.export_dir / (material.removeprefix("/Game/") + ".mat"))
                parameters = data.get("TextureParameters", {})
                reference = next((parameters[k] for k in ("ColorMap", "DecalColor", "Diffuse", "BaseColor") if parameters.get(k)), None)
                if reference is None:
                    raise ValueError("No decal color source: " + material)
                spec["texture"] = texture(reference)
            decals.append(spec)
        result["decals"] = decals
        result["source_particles"] = [entry for entry in components if entry["kind"] == "ParticleSystemComponent"]
        result["particles"] = convert_particles(result["source_particles"], document,
            lambda path: native["properties"](args.export_dir / (path.removeprefix("/Game/") + ".mat")), texture)
        coll_path = next(args.content_dir.rglob(source_name + "_Coll.umap"))
        coll = read_document(coll_path, helper)
        coll_offset = max(map(int, result["nodes"])) + 1
        for index, export in enumerate(coll["Exports"], 1):
            props = {p["Name"]: value(p) for p in export.get("Data", [])}
            result["nodes"][str(index + coll_offset)] = {
                "parent": int(props.get("AttachParent", 0)) + coll_offset if props.get("AttachParent", 0) > 0 else 0,
                "position": props.get("RelativeLocation", {}), "rotation": props.get("RelativeRotation", {}), "scale": props.get("RelativeScale3D", {})}
        blockers = []
        for index, export in enumerate(coll["Exports"], 1):
            if export["ClassIndex"] >= 0 or coll["Imports"][-export["ClassIndex"] - 1]["ObjectName"] != "BrushComponent":
                continue
            props = {p["Name"]: value(p) for p in export.get("Data", [])}
            body = coll["Exports"][int(props["BrushBodySetup"]) - 1]
            hulls = []
            for item in walk(body.get("Data", [])):
                if isinstance(item, dict) and item.get("Name") == "VertexData" and "ArrayPropertyData" in item.get("$type", ""):
                    points = [value(v) for v in item["Value"]]
                    if len(points) >= 4:
                        hulls.append(points)
            if not hulls:
                raise ValueError(f"No source convex hulls at {name}:{index}")
            blockers.append({"node": index + coll_offset, "hulls": hulls})
        result["blockers"] = blockers
        result["source_sublevels"] = {"Art": "geometry, lights, decals, particles", "Coll": "convex blocking volumes",
                                     "GD": "source NPC/event routes; VANITAS gameplay retained", "Sound": "VANITAS street/weather audio retained"}
        report[name] = {"art_models": len(art_models), "decals": len(decals), "blockers": len(blockers),
                        "particle_components": len(result["source_particles"])}
        (output / f"city_{name}.json").write_text(json.dumps(result, ensure_ascii=False, separators=(",", ":")) + "\n")
        print(name, report[name], flush=True)
    (output / "report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n")
    (output / "REVIEW.md").write_text(
        "# Hoàn tất lớp môi trường ba khu phố\n\n"
        "**CHỜ NGƯỜI DÙNG DUYỆT**\n\n"
        "Manifest ghép Art, decal, convex hull và particle từ nguồn cục bộ. "
        "Xem số lượng trong report.json. Render ảnh PNG bằng "
        "tools/view_octopath_map.gd trước khi duyệt; chưa tự ghép vào runtime.\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--content-dir", type=Path, required=True)
    parser.add_argument("--export-dir", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    prepare(parser.parse_args())
