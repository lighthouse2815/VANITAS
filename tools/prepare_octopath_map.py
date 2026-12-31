"""Read a local, unpacked UE4 map into a review-only Godot viewer manifest.

Uses the existing UAssetAPI helper and already imported glTF models. Does not
change the game's scenes or approximate unsupported Unreal geometry/behaviour.
"""

import argparse
import ast
from collections import Counter, defaultdict
import json
from pathlib import Path
import re
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[1]


def value(prop):
    node = prop.get("Value")
    while isinstance(node, list) and len(node) == 1 and "Value" in node[0]:
        node = node[0]["Value"]
    return node


def prepare(source, output, export_dir):
    with tempfile.TemporaryDirectory(prefix="vanitas-map-") as temp:
        dump = Path(temp) / "map.json"
        subprocess.run(
            ["dotnet", "run", "--project", str(ROOT / "tools/octopath_metadata"),
             "--no-restore", "--", str(source), str(dump)], check=True,
        )
        document = json.loads(dump.read_text())
    imports = document["Imports"]
    exports = document["Exports"]
    # Reuse the established export parser without running its conversion jobs.
    parser_path = ROOT / "tools/import_octopath_library.py"
    definitions = ast.Module(body=[n for n in ast.parse(parser_path.read_text()).body
                                  if isinstance(n, ast.FunctionDef) and n.name in
                                  {"resolve", "native_path", "parameter_blocks", "properties"}], type_ignores=[])
    material_paths = defaultdict(list)
    for path in export_dir.rglob("*.mat"):
        material_paths[path.stem].append(path)
    namespace = {"re": re, "SOURCE": export_dir, "RECOVER_MODELS": True, "materials": material_paths}
    exec(compile(definitions, str(parser_path), "exec"), namespace)
    material_specs = {}
    material_issues = {}

    def material_spec(package_name):
        if package_name in material_specs or package_name in material_issues:
            return package_name if package_name in material_specs else None
        try:
            path = export_dir / (package_name.removeprefix("/Game/") + ".mat")
            native = namespace["properties"](path)
            params = native.get("TextureParameters", {})
            ground = bool(params.get("GrdV1_Texture_cl"))
            if ground:
                reference = params["GrdV1_Texture_cl"]
            else:
                mapping = dict(line.split("=", 1) for line in path.read_text().splitlines() if "=" in line)
                diffuse = mapping.get("Diffuse")
                references = {ref for ref in native.get("References", []) if ref.rsplit(".", 1)[-1] == diffuse}
                if len(references) != 1:
                    raise ValueError("Diffuse reference absent or ambiguous")
                reference = references.pop()
            texture_path = ROOT / "assets/octopath" / namespace["native_path"](reference, ".png").relative_to(export_dir)
            if not texture_path.is_file():
                raise ValueError("Converted texture absent")
            if any(token in texture_path.name for token in ("Dummy", "Placeholder", "BlankWhite", "Default_Material")):
                raise ValueError("Shader input is a placeholder, not a resolved color texture")
            blend = native.get("BlendMode", "BLEND_Opaque")
            if any(mode in blend for mode in ("Additive", "Modulate", "AlphaComposite")):
                raise ValueError("Unsupported blend: " + blend)
            material_specs[package_name] = {
                "texture": "res://" + texture_path.relative_to(ROOT).as_posix(),
                "ground": ground, "blend": blend, "two_sided": native.get("TwoSided") == "true",
                "cutoff": float(native.get("OpacityMaskClipValue", "0.333")),
            }
            return package_name
        except (OSError, ValueError, KeyError) as error:
            material_issues[package_name] = str(error)
            return None

    def package(index):
        entry = imports[-index - 1]
        while entry["OuterIndex"] < 0:
            entry = imports[-entry["OuterIndex"] - 1]
        return entry["ObjectName"]

    nodes = {}
    models = []
    skipped = []
    classes = Counter()
    for index, export in enumerate(exports, 1):
        kind = imports[-export["ClassIndex"] - 1]["ObjectName"] if export["ClassIndex"] < 0 else "LocalClass"
        classes[kind] += 1
        props = {p["Name"]: value(p) for p in export.get("Data", [])}
        nodes[str(index)] = {
            "parent": props.get("AttachParent", 0),
            "position": props.get("RelativeLocation", {}),
            "rotation": props.get("RelativeRotation", {}),
            "scale": props.get("RelativeScale3D", {}),
        }
        if kind != "StaticMeshComponent":
            continue
        ref = props.get("StaticMesh", 0)
        reason = None
        path = None
        if props.get("bVisible") is False or props.get("bHiddenInGame") is True:
            reason = "hidden component"
        elif ref >= 0:
            reason = "mesh inherited from blueprint template, not resolved"
        else:
            source_package = package(ref)
            if source_package.startswith("/Game/"):
                relative = "assets/octopath/" + source_package[6:] + ".gltf"
                if (ROOT / relative).is_file():
                    path = "res://" + relative
                else:
                    reason = "no converted glTF: " + source_package
            else:
                reason = "non-game mesh: " + source_package
        if path:
            entry = {"node": index, "model": path, "name": export["ObjectName"], "materials": {}}
            overrides = next((p["Value"] for p in export.get("Data", []) if p["Name"] == "OverrideMaterials"), [])
            gltf = json.loads((ROOT / path[6:]).read_text())
            for slot, override in enumerate(overrides):
                ref = override["Value"]
                if ref < 0 and slot < len(gltf.get("materials", [])):
                    key = material_spec(package(ref))
                    if key:
                        entry["materials"][gltf["materials"][slot]["name"]] = key
            for material in gltf.get("materials", []):
                if material["name"] in entry["materials"]:
                    continue
                texture_index = material.get("pbrMetallicRoughness", {}).get("baseColorTexture", {}).get("index")
                if texture_index is None:
                    continue
                uri = gltf["images"][gltf["textures"][texture_index]["source"]]["uri"]
                if "Dummy" not in uri:
                    continue
                matches = material_paths.get(material["name"], [])
                if len(matches) == 1:
                    key = material_spec("/Game/" + matches[0].relative_to(export_dir).with_suffix("").as_posix())
                    if key:
                        entry["materials"][material["name"]] = key
            models.append(entry)
        else:
            skipped.append({"node": index, "reason": reason})
    if not models:
        raise RuntimeError("No supported static meshes; no preview produced")
    output.mkdir(parents=True, exist_ok=True)
    manifest = {"map": source.stem, "nodes": nodes, "models": models, "materials": material_specs}
    for export in exports:
        if export["ClassIndex"] < 0 and imports[-export["ClassIndex"] - 1]["ObjectName"] == "KSPlayerStart_C":
            props = {p["Name"]: value(p) for p in export.get("Data", [])}
            if props.get("RootComponent", 0) > 0:
                manifest["spawn"] = props["RootComponent"]
                break
    (output / "map.json").write_text(json.dumps(manifest, ensure_ascii=False, separators=(",", ":")) + "\n")
    report = {"source": str(source), "models": len(models), "unique_models": len({m["model"] for m in models}),
              "classes": dict(classes), "skipped_static_meshes": skipped,
              "material_overrides": len(material_specs), "unresolved_materials": material_issues,
              "ground_material_limit": "Primary source color with Godot world triplanar projection at 0.25/m; Unreal blend weights, POM and UV parameters are not reproduced"}
    (output / "report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n")
    (output / "REVIEW.md").write_text(
        f"# {source.stem} — bản xem bố cục gốc\n\n**CHỜ NGƯỜI DÙNG DUYỆT**\n\n"
        f"Đọc {len(models)} instance từ file map cục bộ, dùng {report['unique_models']} glTF đã có. "
        "Giữ chuỗi AttachParent, vị trí, góc xoay và tỉ lệ của component. "
        "Đổi trục và centimet theo exporter glTF của UE Viewer.\n\n"
        "Đây là bản xem hình học một sublevel, không phải bản chơi hoàn chỉnh. "
        "Chưa chuyển landscape, foliage instance, spline mesh, blueprint template, "
        "ánh sáng, nước, particle, NPC, va chạm và gameplay Unreal. "
        "Material override dùng texture nguồn; nền dùng lớp màu chính và triplanar Godot "
        "0,25/m, chưa có blend/POM/UV gốc. "
        "Ẩn bề mặt còn dùng texture dummy/placeholder; không hiển thị chúng thành cảnh hoàn chỉnh. "
        "Không tạo mặt đất hay vật thể giả thay phần thiếu. Xem report.json.\n\n"
        "Điều khiển: giữ chuột phải và rê để nhìn; WASD di chuyển, Q/E xuống/lên, "
        "Shift bay nhanh, cuộn chuột đổi tốc độ, R về góc đầu, Esc thoát. "
        "F chuyển góc tổng quan/đường phố. Ảnh preview.png là ảnh chụp từ viewer.\n"
    )
    print(f"Prepared {source.stem}: {len(models)} instances, {len(skipped)} skipped; {output / 'map.json'}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="Local unpacked .umap")
    parser.add_argument("--output", required=True, type=Path, help="New proposal directory")
    parser.add_argument("--export-dir", required=True, type=Path, help="Existing UE Viewer export directory")
    args = parser.parse_args()
    source = args.source.resolve(strict=True)
    output = args.output.resolve()
    proposals = ROOT / "art_source/proposals"
    if source.suffix != ".umap" or not output.is_relative_to(proposals):
        parser.error("Use a .umap source and an output beneath art_source/proposals")
    if output.exists():
        parser.error("Output already exists; choose a new proposal directory")
    prepare(source, output, args.export_dir.resolve(strict=True))
