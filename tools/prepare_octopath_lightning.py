"""Prepare mesh-material samples from an exported UAssetAPI particle JSON.

python3 tools/prepare_octopath_lightning.py EXPORT_DIRECTORY PARTICLE_JSON PROPOSAL_DIRECTORY
The JSON must be FxPS_Btl_Tar_Thunder_All_A from the provided local game.
"""
import ast
from collections import defaultdict
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path(sys.argv[1]).resolve()
particle = json.loads(Path(sys.argv[2]).read_text())
output = Path(sys.argv[3]).resolve()
if output.exists() or not output.is_relative_to(ROOT / "art_source/proposals"):
    raise ValueError("Choose a new proposal directory")


def value(node):
    if isinstance(node, list):
        if node and all(isinstance(x, dict) and "Name" in x and "Value" in x for x in node) and len({x["Name"] for x in node}) == len(node):
            return {x["Name"]: value(x["Value"]) for x in node}
        return [value(x) for x in node]
    if isinstance(node, dict):
        return value(node["Value"]) if "Value" in node else {k: value(v) for k, v in node.items() if k != "$type"}
    return node


def properties(export):
    return {x["Name"]: value(x.get("Value", x.get("EnumValue"))) for x in export.get("Data", [])}


def reference(index):
    if index >= 0:
        raise ValueError("Expected external reference")
    entry = particle["Imports"][-index - 1]
    outer = entry
    while outer["OuterIndex"] < 0:
        outer = particle["Imports"][-outer["OuterIndex"] - 1]
    package = outer["ObjectName"]
    if not package.startswith("/Game/"):
        raise ValueError("Expected game content")
    return package.removeprefix("/Game/")


parser = ROOT / "tools/import_octopath_library.py"
definitions = ast.Module(body=[n for n in ast.parse(parser.read_text()).body if isinstance(n, ast.FunctionDef) and n.name in {"resolve", "native_path", "parameter_blocks", "properties"}], type_ignores=[])
materials = defaultdict(list)
for path in SOURCE.rglob("*.mat"):
    materials[path.stem].append(path)
namespace = dict(re=re, SOURCE=SOURCE, RECOVER_MODELS=True, materials=materials)
exec(compile(definitions, str(parser), "exec"), namespace)
entries = {e["source"]: e for e in json.loads((ROOT / "assets/octopath/recovered_models/manifest.json").read_text())}
systems = [e for e in particle["Exports"] if e["ClassIndex"] < 0 and particle["Imports"][-e["ClassIndex"] - 1]["ObjectName"] == "ParticleSystem"]
if len(systems) != 1 or systems[0]["ObjectName"] != "FxPS_Btl_Tar_Thunder_All_A":
    raise ValueError("Unexpected source particle system")
specs, models, links = {}, {}, []
for emitter_index in properties(systems[0])["Emitters"].values():
    emitter = properties(particle["Exports"][emitter_index - 1])
    for lod_index in emitter["LODLevels"].values():
        lod = properties(particle["Exports"][lod_index - 1])
        if not lod.get("bEnabled", True) or not lod.get("TypeDataModule"):
            continue
        typed = properties(particle["Exports"][lod["TypeDataModule"] - 1])
        if not typed.get("bOverrideMaterial", False) or not typed.get("Mesh"):
            continue
        mesh_source = reference(typed["Mesh"]) + ".gltf"
        if mesh_source not in entries:
            continue
        required = properties(particle["Exports"][lod["RequiredModule"] - 1])
        mat_source = reference(required["Material"]) + ".mat"
        if Path(mat_source).stem not in {"FxMii_LIghtningMdl_A", "FxMii_LightningShock_A"}:
            raise ValueError("Material needs its own conversion: " + mat_source)
        native = namespace["properties"](SOURCE / mat_source)
        textures = native["TextureParameters"]
        scalars = native["ScalarParameters"]
        key = Path(mat_source).stem
        def texture(role):
            path = ROOT / "assets/octopath" / namespace["native_path"](textures[role], ".png").relative_to(SOURCE)
            if not path.is_file():
                raise ValueError("Missing " + role)
            return "res://" + path.relative_to(ROOT).as_posix()
        specs[key] = {"kind": "mesh_fx", "base": texture("BaseTexture"), "opacity": texture("OpacityTexture"), "tile": [scalars["BaseTexTill_U"], scalars["BaseTexTill_V"]], "scroll": [scalars["BaseTexSpd_X"], scalars["BaseTexSpd_Y"]], "mask_tile": [scalars["OpacityTexTile_U"], scalars["OpacityTexTile_V"]], "mask_scroll": [scalars["OpacityTexSpd_X"], scalars["OpacityTexSpd_Y"]], "mask_turns": scalars["OpacityTexRotAngle"], "opacity_power": scalars["OpacityPower"], "source": mat_source}
        entry = entries[mesh_source]
        document = json.loads((SOURCE / mesh_source).read_text())
        bindings = []
        for mesh in document["meshes"]:
            for index, primitive in enumerate(mesh["primitives"]):
                name = document["materials"][primitive["material"]]["name"]
                if name != "dummy_material_0":
                    raise ValueError("Refusing to replace existing source material")
                bindings.append({"mesh": mesh["name"], "surface": index, "expected_surfaces": len(mesh["primitives"]), "material": key, "source_material": name})
        if mesh_source in models and models[mesh_source]["bindings"] != bindings:
            raise ValueError("Mesh has multiple active material variants")
        models[mesh_source] = {"source": mesh_source, "model": "res://assets/octopath/" + entry["file"], "bindings": bindings, "unresolved": []}
        links.append({"emitter": emitter["EmitterName"], "lod_export": lod_index, "mesh": mesh_source, "material": mat_source})
output.mkdir(parents=True)
(output / "plan.json").write_text(json.dumps({"status": "TỰ DUYỆT THEO CHỈ THỊ NGƯỜI DÙNG", "materials": specs, "models": list(models.values()), "pending": [], "source_particle": "Effect/Resource/Particles/Btl/CommonMagic/FxPS_Btl_Tar_Thunder_All_A.uasset", "source_links": links, "source_recovery_unchanged": True}, ensure_ascii=False, indent=2) + "\n")
print("Linked FX samples:", len(models), "meshes,", len(specs), "materials,", len(links), "active emitter links")
