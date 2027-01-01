"""Read a local, unpacked UE4 map into a review-only Godot viewer manifest.

Uses the existing UAssetAPI helper and already imported glTF models. Does not
change the game's scenes or approximate unsupported Unreal geometry/behaviour.
"""

import argparse
import ast
import base64
from collections import Counter, defaultdict
import json
import math
from pathlib import Path
import re
import subprocess
import struct
import tempfile


ROOT = Path(__file__).resolve().parents[1]


def value(prop):
    if "EnumValue" in prop:
        return prop["EnumValue"]
    node = prop.get("Value")
    while isinstance(node, list) and len(node) == 1 and isinstance(node[0], dict) and "Value" in node[0]:
        node = node[0]["Value"]
    return node


def read_document(source, helper):
    with tempfile.TemporaryDirectory(prefix="vanitas-map-") as temp:
        dump = Path(temp) / "map.json"
        subprocess.run(
            ["dotnet", str(helper), str(source), str(dump)], check=True,
        )
        return json.loads(dump.read_text())


def plain(node):
    """Decode tagged structs for the scene-component conversion report."""
    if isinstance(node, list):
        if node and all(isinstance(x, dict) and "Name" in x for x in node) and len({x["Name"] for x in node}) == len(node):
            return {x["Name"]: plain(x) for x in node}
        return [plain(x) for x in node]
    if isinstance(node, dict):
        if "EnumValue" in node:
            return node["EnumValue"]
        if "Value" in node:
            return plain(node["Value"])
        return {k: plain(v) for k, v in node.items() if k != "$type"}
    return node


def prepare(source, output, export_dir, content_dir=None, environment=False):
    subprocess.run(["dotnet", "build", str(ROOT / "tools/octopath_metadata"),
                    "--no-restore", "--nologo", "--verbosity", "quiet"], check=True)
    helper = Path(subprocess.check_output(
        ["dotnet", "msbuild", str(ROOT / "tools/octopath_metadata/metadata.csproj"),
         "-getProperty:TargetPath", "-nologo"], text=True).strip())
    document = read_document(source, helper)
    imports = document["Imports"]
    exports = document["Exports"]
    documents = {}
    resolved_properties = {}
    template_issues = {}
    inherited_meshes = 0

    def package(index, owner=document):
        if index >= 0:
            raise ValueError("Expected an external package reference")
        entries = owner["Imports"]
        entry = entries[-index - 1]
        while entry["OuterIndex"] < 0:
            entry = entries[-entry["OuterIndex"] - 1]
        return entry["ObjectName"]

    def properties(owner, index, active=frozenset()):
        key = (id(owner), index)
        if key in resolved_properties:
            return resolved_properties[key]
        if key in active:
            raise ValueError("Cyclic Blueprint template reference")
        entry = owner["Exports"][index - 1]
        result = {}
        template = entry.get("TemplateIndex", 0)
        if content_dir is not None and template:
            if template > 0:
                result.update(properties(owner, template, active | {key}))
            else:
                name = owner["Imports"][-template - 1]["ObjectName"]
                path = package(template, owner)
                if path.startswith("/Game/"):
                    try:
                        if path not in documents:
                            file = (content_dir / (path[6:] + ".uasset")).resolve()
                            if not file.is_relative_to(content_dir):
                                raise ValueError("Template path outside content directory")
                            documents[path] = read_document(file, helper)
                        blueprint = documents[path]
                        matches = [i for i, item in enumerate(blueprint["Exports"], 1)
                                   if item["ObjectName"] == name]
                        if len(matches) != 1:
                            raise ValueError("Template export absent or ambiguous")
                        result.update(properties(blueprint, matches[0], active | {key}))
                    except (OSError, ValueError, subprocess.CalledProcessError) as error:
                        template_issues[path + ":" + name] = str(error)
        # Keep the owning document with every property: indices are package-local.
        for prop in entry.get("Data", []):
            if prop["Name"] == "OverrideMaterials":
                slots = list(result.get("ResolvedMaterialSlots", ({"Value": []}, owner))[0]["Value"])
                for slot, override in enumerate(prop["Value"]):
                    while len(slots) <= slot:
                        slots.append(None)
                    ref = override["Value"]
                    if ref < 0:
                        slots[slot] = package(ref, owner)
                result["ResolvedMaterialSlots"] = ({"Value": slots}, owner)
            result[prop["Name"]] = (prop, owner)
        resolved_properties[key] = result
        return result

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
        if environment and "/Water/Material/EnvWtrMi_Ocean_" in package_name:
            material_specs[package_name] = {"resource": "res://assets/materials/district_ocean.tres", "kind": "water"}
            return package_name
        try:
            if package_name == "/Game/Environment/Material/Black" and content_dir is not None:
                native = read_document(content_dir / "Environment/Material/Black.uasset", helper)
                props = {p["Name"]: value(p) for p in native["Exports"][0]["Data"]}
                color = props["EmissiveColor"]
                while isinstance(color, dict) and "Value" in color:
                    color = color["Value"]
                if props.get("ShadingModel") != "MSM_Unlit" or any(int(v.strip()) for v in color.split(",")):
                    raise ValueError("Source Black material changed")
                material_specs[package_name] = {"color": "000000", "unlit": True, "ground": False,
                                                "two_sided": False, "blend": "BLEND_Opaque", "cutoff": 0.333}
                return package_name
            path = export_dir / (package_name.removeprefix("/Game/") + ".mat")
            native = namespace["properties"](path)
            params = native.get("TextureParameters", {})
            ground_key = "GrdRes_Texture_cl" if "/Landscape/" in package_name and "_Parts" in package_name else "GrdV1_Texture_cl"
            ground = bool(params.get(ground_key))
            if ground:
                reference = params[ground_key]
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

    nodes = {}
    models = []
    skipped = []
    classes = Counter()
    scene_components = []
    for index, export in enumerate(exports, 1):
        kind = imports[-export["ClassIndex"] - 1]["ObjectName"] if export["ClassIndex"] < 0 else "LocalClass"
        classes[kind] += 1
        own_props = {p["Name"]: p for p in export.get("Data", [])}
        fields = properties(document, index) if kind.endswith("Component") else {
            name: (p, document) for name, p in own_props.items()}
        props = {name: value(p) for name, (p, _) in fields.items()}
        nodes[str(index)] = {
            # Do not mistake a Blueprint-local parent index for a map export.
            "parent": value(own_props["AttachParent"]) if "AttachParent" in own_props else 0,
            "position": props.get("RelativeLocation", {}),
            "rotation": props.get("RelativeRotation", {}),
            "scale": props.get("RelativeScale3D", {}),
        }
        if kind in {"DecalComponent", "ParticleSystemComponent", "TimeZoneEmitterComponent", "AtomComponent"}:
            spec = {"node": index, "kind": kind, "name": export["ObjectName"],
                    "properties": {name: plain(p) for name, (p, _) in fields.items()}}
            for field in ("Template", "DecalMaterial"):
                if field not in fields:
                    continue
                prop, owner = fields[field]
                reference = value(prop)
                while isinstance(reference, int) and reference > 0:
                    parent = owner["Exports"][reference - 1]
                    reference = next((value(p) for p in parent.get("Data", []) if p["Name"] == "Parent"), 0)
                if isinstance(reference, int) and reference < 0:
                    spec["properties"][field] = package(reference, owner)
            scene_components.append(spec)
        if kind not in {"StaticMeshComponent", "FoliageInstancedStaticMeshComponent"}:
            continue
        ref = props.get("StaticMesh", 0)
        reason = None
        path = None
        if ("StaticMesh" not in own_props and
                props.get("CreationMethod") == "EComponentCreationMethod::UserConstructionScript"):
            reason = "construction-script component requires Unreal execution"
        elif props.get("bVisible") is False or props.get("bHiddenInGame") is True:
            reason = "hidden component"
        elif ref >= 0:
            reason = "mesh inherited from blueprint template, not resolved"
        else:
            source_package = package(ref, fields["StaticMesh"][1])
            if source_package.rsplit("/", 1)[-1] in {
                    "SM_SkySphere_VEA", "SM_GodRay_Plane", "SM_CandlePlane", "SM_FogSheet_Plane"}:
                reason = "sky/FX geometry requires Unreal shader; excluded from bounds"
            elif source_package.startswith("/Game/"):
                relative = "assets/octopath/" + source_package[6:] + ".gltf"
                if (ROOT / relative).is_file():
                    path = "res://" + relative
                else:
                    reason = "no converted glTF: " + source_package
            else:
                reason = "non-game mesh: " + source_package
        if path:
            entry = {"node": index, "model": path, "name": export["ObjectName"], "materials": {}}
            if kind == "FoliageInstancedStaticMeshComponent":
                raw = base64.b64decode(export["Extras"], validate=True)
                header = struct.unpack_from("<4i", raw)
                count = int(props.get("NumBuiltInstances", 0))
                if header != (0, 1, 64, count) or count != int(props.get("InstanceCountToRender", 0)):
                    raise ValueError(f"Unsupported foliage serialization at {index}: {header}")
                matrices = list(struct.iter_unpack("<16f", raw[16:16 + count * 64]))
                if len(matrices) != count or any(not all(math.isfinite(v) for v in m) or
                        any(m[i] != 0 for i in (3, 7, 11)) or m[15] != 1 for m in matrices):
                    raise ValueError(f"Invalid foliage transforms at {index}")
                if not count:
                    continue
                bounds = {p["Name"]: value(p) for p in props["CacheMeshExtendedBounds"]}
                origin, extent = bounds["Origin"], bounds["BoxExtent"]
                points = []
                for matrix in matrices:
                    for signs in ((x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)):
                        point = [float(origin[k]) + signs[i] * float(extent[k]) for i, k in enumerate(("X", "Y", "Z"))]
                        points.append([sum(point[i] * matrix[i * 4 + axis] for i in range(3)) + matrix[12 + axis] for axis in range(3)])
                expected = props["BuiltInstanceBounds"]
                for axis, key in enumerate(("X", "Y", "Z")):
                    if abs(min(p[axis] for p in points) - float(expected["Min"][key])) > 0.25 or abs(max(p[axis] for p in points) - float(expected["Max"][key])) > 0.25:
                        raise ValueError(f"Foliage instance bounds differ from source at {index}")
                entry.update(instances=matrices, no_collision=True, foliage=True)
            if "StaticMesh" not in own_props:
                inherited_meshes += 1
            overrides = fields.get("ResolvedMaterialSlots", ({"Value": []}, document))[0]["Value"]
            gltf = json.loads((ROOT / path[6:]).read_text())
            for slot, override in enumerate(overrides):
                if override is not None and slot < len(gltf.get("materials", [])):
                    key = material_spec(override)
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
            # These source support planes have the editor grid rather than an art material.
            support_materials = {
                ("Twn_Sea_1_1_A", 3553): "/Game/Environment/Resource/Modular/EnvMdr_Sea_A/Material/EnvMdrMi_Sea_A_GrdWall_A",
                ("Twn_Fst_3_1_B", 3126): "/Game/Environment/Resource/Landscape/EnvLsc_Forest/Material/EnvLndMii_Forest_A_Parts",
            }
            if environment and (source.stem, index) in support_materials:
                key = material_spec(support_materials[(source.stem, index)])
                if key:
                    entry["materials"]["WorldGridMaterial"] = key
            models.append(entry)
        else:
            skipped.append({"node": index, "reason": reason})
    if not models:
        raise RuntimeError("No supported static meshes; no preview produced")
    output.mkdir(parents=True, exist_ok=True)
    (output / "scene-components.json").write_text(json.dumps(scene_components, ensure_ascii=False, indent=2) + "\n")
    manifest = {"map": source.stem, "nodes": nodes, "models": models, "materials": material_specs}
    for export in exports:
        if export["ClassIndex"] < 0 and imports[-export["ClassIndex"] - 1]["ObjectName"] == "KSPlayerStart_C":
            props = {p["Name"]: value(p) for p in export.get("Data", [])}
            if props.get("RootComponent", 0) > 0:
                manifest["spawn"] = props["RootComponent"]
                break
    (output / "map.json").write_text(json.dumps(manifest, ensure_ascii=False, separators=(",", ":")) + "\n")
    report = {"source": str(source), "models": len(models), "unique_models": len({m["model"] for m in models}),
              "inherited_meshes": inherited_meshes, "template_packages": len(documents),
              "unresolved_templates": template_issues,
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
        f"Đã đọc {inherited_meshes} mesh kế thừa qua TemplateIndex; chưa chạy construction script. "
        "Chưa chuyển landscape, foliage instance, spline mesh, "
        "ánh sáng, nước, particle, NPC, va chạm và gameplay Unreal. "
        "Material override dùng texture nguồn; nền dùng lớp màu chính và triplanar Godot "
        "0,25/m, chưa có blend/POM/UV gốc. "
        "Ẩn bề mặt còn dùng texture dummy/placeholder; không hiển thị chúng thành cảnh hoàn chỉnh. "
        "Không tạo mặt đất hay vật thể giả thay phần thiếu. Xem report.json.\n\n"
        "Điều khiển: giữ chuột phải và rê để nhìn; WASD di chuyển, Q/E xuống/lên, "
        "Shift bay nhanh, cuộn chuột đổi tốc độ, R về góc đầu, Esc thoát. "
        "F chuyển góc tổng quan/đường phố. Ảnh preview.png là ảnh chụp từ viewer.\n"
    )
    if environment:
        # The terrain builder reads lossless source PNGs offline, preserving the
        # packed height bytes independently of Godot's texture import settings.
        def texture(reference):
            if reference > 0:
                relative = source.relative_to(content_dir).with_suffix("") / exports[reference - 1]["ObjectName"]
            else:
                relative = Path(package(reference).removeprefix("/Game/"))
            path = ROOT / "assets/octopath" / relative.with_suffix(".png")
            if not path.is_file():
                raise ValueError("Missing source terrain texture: " + str(relative))
            return "res://" + path.relative_to(ROOT).as_posix()

        terrain = []
        for index, export in enumerate(exports, 1):
            if export["ClassIndex"] >= 0 or imports[-export["ClassIndex"] - 1]["ObjectName"] != "LandscapeComponent":
                continue
            props = {p["Name"]: value(p) for p in export.get("Data", [])}
            actor = exports[export["OuterIndex"] - 1]
            actor_props = {p["Name"]: value(p) for p in actor.get("Data", [])}
            source_material = package(actor_props["LandscapeMaterial"])
            native = namespace["properties"](export_dir / (source_material.removeprefix("/Game/") + ".mat"))
            textures = []
            for role in ("GrdGrass", "GrdRoad", "WallV1", "GrdRes"):
                reference = native["TextureParameters"][role + "_Texture_cl"]
                path = ROOT / "assets/octopath" / namespace["native_path"](reference, ".png").relative_to(export_dir)
                if not path.is_file():
                    raise ValueError("Missing landscape layer: " + str(path))
                textures.append("res://" + path.relative_to(ROOT).as_posix())
            allocations = next(p["Value"] for p in export["Data"] if p["Name"] == "WeightmapLayerAllocations")
            layers = []
            for allocation in allocations:
                fields = {p["Name"]: value(p) for p in allocation["Value"]}
                name = package(fields["LayerInfo"]).rsplit("/", 1)[-1]
                role = next((slot for prefix, slot in (("Road_", 1), ("Cliff_", 2), ("GrdRes_", 3)) if name.startswith(prefix)), None)
                if role is not None:
                    layers.append({"role": role, "texture": int(fields["WeightmapTextureIndex"]),
                                   "channel": int(fields["WeightmapTextureChannel"])})
            weights = next(p["Value"] for p in export["Data"] if p["Name"] == "WeightmapTextures")
            terrain.append({"node": index, "heightmap": texture(props["HeightmapTexture"]),
                            "height_bias": props["HeightmapScaleBias"], "weight_bias": props["WeightmapScaleBias"],
                            "quads": props["ComponentSizeQuads"], "subsection_quads": props["SubsectionSizeQuads"],
                            "subsections": props["NumSubsections"], "bounds": props["CachedLocalBox"],
                            "weightmaps": [texture(item["Value"]) for item in weights],
                            "layers": layers, "textures": textures})
        water_splines, scenery_splines, effect_planes, lights = [], [], [], []
        for index, export in enumerate(exports, 1):
            if export["ClassIndex"] >= 0:
                continue
            kind = imports[-export["ClassIndex"] - 1]["ObjectName"]
            if kind not in {"SplineMeshComponent", "StaticMeshComponent", "PointLightComponent"}:
                continue
            fields = properties(document, index)
            props = {name: value(p) for name, (p, _) in fields.items()}
            if props.get("bVisible") is False or props.get("bHiddenInGame") is True:
                continue
            if kind == "PointLightComponent":
                if props.get("Intensity", 0) > 0 and props.get("bAffectsWorld") is not False:
                    color = props.get("LightColor", {"R": 255, "G": 255, "B": 255})
                    if isinstance(color, str):
                        # UAssetAPI serializes System.Drawing.Color as A, R, G, B.
                        channels = [int(channel.strip()) for channel in color.split(",")]
                        color = dict(zip(("R", "G", "B"), channels[-3:]))
                    lights.append({"node": index, "intensity": props["Intensity"],
                                   "radius": props.get("AttenuationRadius", 1000),
                                   "color": color})
                continue
            reference = props.get("StaticMesh", 0)
            if reference >= 0:
                continue
            mesh_package = package(reference, fields["StaticMesh"][1])
            relative = Path("assets/octopath") / (mesh_package.removeprefix("/Game/") + ".gltf")
            spline_mesh = mesh_package.rsplit("/", 1)[-1]
            if kind == "SplineMeshComponent" and spline_mesh in {
                    "SM_River_Plane", "EnvWtrMD_Cascade_D",
                    "EnvObjMD_Flag_A_Garland_A_RopeOnly_S", "EnvObjMD_Flag_A_Garland_A_RopeOnly_L",
                    "EnvMdrMD_Sea_Aqueduct_B", "EnvObjMD_Stairs_A_Large", "EnvObjMD_Stairs_B_Small",
                    "EnvFldMD_Grass_J_Flower_B"}:
                if not (ROOT / relative).is_file():
                    raise ValueError("Missing source spline mesh: " + str(relative))
                spline = {p["Name"]: value(p) for p in fields["SplineParams"][0]["Value"]}
                entry = {"node": index, "model": "res://" + relative.as_posix(),
                         "spline": spline, "axis": props.get("ForwardAxis", "ESplineMeshAxis::X"),
                         "up": props.get("SplineUpDir", {"X": 0, "Y": 0, "Z": 1})}
                if spline_mesh in {"SM_River_Plane", "EnvWtrMD_Cascade_D"}:
                    entry["cascade"] = "Cascade" in mesh_package
                    water_splines.append(entry)
                else:
                    entry["materials"] = {}
                    gltf = json.loads((ROOT / relative).read_text())
                    slots = fields.get("ResolvedMaterialSlots", ({"Value": []}, document))[0]["Value"]
                    for slot, material in enumerate(gltf.get("materials", [])):
                        key = slots[slot] if slot < len(slots) else None
                        if key is None:
                            matches = material_paths.get(material["name"], [])
                            if len(matches) == 1:
                                key = "/Game/" + matches[0].relative_to(export_dir).with_suffix("").as_posix()
                        resolved = material_spec(key) if key else None
                        if resolved:
                            entry["materials"][material["name"]] = resolved
                    entry["no_collision"] = "RopeOnly" in spline_mesh or "Flower" in spline_mesh
                    scenery_splines.append(entry)
            elif kind == "StaticMeshComponent" and mesh_package.rsplit("/", 1)[-1] in {"SM_CandlePlane", "SM_GodRay_Plane", "SM_FogSheet_Plane"}:
                if not (ROOT / relative).is_file():
                    relative = Path("assets/octopath/recovered_models") / (mesh_package.removeprefix("/Game/") + ".gltf")
                if (ROOT / relative).is_file():
                    slots = list(props.get("ResolvedMaterialSlots", []))
                    if "OverrideMaterials" in fields:
                        overrides, owner = fields["OverrideMaterials"]
                        for slot, override in enumerate(overrides["Value"]):
                            reference = override["Value"]
                            while reference > 0:
                                entry = owner["Exports"][reference - 1]
                                reference = next((value(p) for p in entry.get("Data", []) if p["Name"] == "Parent"), 0)
                            while len(slots) <= slot:
                                slots.append(None)
                            if reference < 0:
                                slots[slot] = package(reference, owner)
                    gltf = json.loads((ROOT / relative).read_text())
                    bindings = {}
                    for slot, material in enumerate(gltf.get("materials", [])):
                        key = slots[slot] if slot < len(slots) else None
                        if key is None:
                            matches = material_paths.get(material["name"], [])
                            if len(matches) == 1:
                                key = "/Game/" + matches[0].relative_to(export_dir).with_suffix("").as_posix()
                        if key is None:
                            continue
                        native = namespace["properties"](export_dir / (key.removeprefix("/Game/") + ".mat"))
                        scalars = native.get("ScalarParameters", {})
                        if "CandleFire" in key:
                            material_specs[key] = {"resource": "res://assets/materials/district_flame.tres", "kind": "flame",
                                                   "parameters": {"play_rate": scalars.get("PlayRate", 0.7),
                                                                  "night_only": scalars.get("NoNoonFire", 0) > 0}}
                        elif "GodRay" in key and native.get("TextureParameters", {}).get("Mask", "").endswith("T_GodRay_Mask01.T_GodRay_Mask01"):
                            material_specs[key] = {"resource": "res://assets/materials/district_sunray.tres", "kind": "sunray",
                                                   "parameters": {"strength": scalars.get("Brightness", 0.3)}}
                        else:
                            continue
                        bindings[material["name"]] = key
                    if bindings:
                        effect_planes.append({"node": index, "model": "res://" + relative.as_posix(),
                                              "materials": bindings, "effect": True, "no_collision": True})
        for water in water_splines:
            key = "VANITAS/Cascade" if water["cascade"] else "VANITAS/River"
            material_specs[key] = {"resource": "res://assets/materials/natural_map/waterfall.tres" if water["cascade"] else "res://assets/materials/district_ocean.tres", "kind": "water"}
            if water["cascade"]:
                material_specs[key]["parameters"] = {"flow_direction": -1.0, "fade_edges": False,
                                                      "spatial_variation": 1.0, "foam_strength": 0.65,
                                                      "basin_foam": 0.3}
            gltf = json.loads((ROOT / water["model"].removeprefix("res://")).read_text())
            water["materials"] = {material["name"]: key for material in gltf["materials"]}
            water["no_collision"] = True
        models.extend(water_splines)
        models.extend(scenery_splines)
        models.extend(effect_planes)
        manifest["lights"] = lights
        (output / "map.json").write_text(json.dumps(manifest, ensure_ascii=False, separators=(",", ":")) + "\n")
        report["water_splines"] = len(water_splines)
        report["scenery_splines"] = len(scenery_splines)
        report["effect_planes"] = len(effect_planes)
        report["source_lights"] = len(lights)
        report["models"] = len(models)
        report["material_overrides"] = len(material_specs)
        report["unique_models"] = len({m["model"] for m in models})
        restored = {entry["node"] for entry in effect_planes}
        report["skipped_static_meshes"] = [entry for entry in skipped if entry["node"] not in restored]
        (output / "report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n")
        plan = {"manifest": "res://" + (output / "map.json").relative_to(ROOT).as_posix(),
                "terrain": terrain, "water_splines": water_splines, "effect_planes": effect_planes, "lights": lights}
        (output / "environment-plan.json").write_text(json.dumps(
            plan,
            ensure_ascii=False, indent=2) + "\n")
        with (output / "REVIEW.md").open("a") as review:
            review.write(
                f"\n## Phần môi trường bổ sung\n\n"
                f"Kế hoạch chứa {len(terrain)} mảnh terrain gốc để xuất bằng tools/build_octopath_landscapes.gd. "
                f"Manifest đã thêm {len(water_splines)} spline nước, {len(effect_planes)} mặt phẳng hiệu ứng "
                f"và {len(lights)} đèn nguồn. Nước và FX dùng shader tương ứng của Godot, "
                "chưa chuyển đầy đủ graph, dither, decal hoặc particle Unreal.\n")
    print(f"Prepared {source.stem}: {len(models)} instances, {len(report['skipped_static_meshes'])} skipped; {output / 'map.json'}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="Local unpacked .umap")
    parser.add_argument("--output", required=True, type=Path, help="New proposal directory")
    parser.add_argument("--export-dir", required=True, type=Path, help="Existing UE Viewer export directory")
    parser.add_argument("--content-dir", type=Path, help="Local unpacked Content root for Blueprint templates")
    parser.add_argument("--environment", action="store_true", help="Prepare an offline landscape conversion plan")
    args = parser.parse_args()
    source = args.source.resolve(strict=True)
    output = args.output.resolve()
    proposals = ROOT / "art_source/proposals"
    if source.suffix != ".umap" or not output.is_relative_to(proposals):
        parser.error("Use a .umap source and an output beneath art_source/proposals")
    if output.exists():
        parser.error("Output already exists; choose a new proposal directory")
    if args.environment and not args.content_dir:
        parser.error("--environment requires --content-dir")
    prepare(source, output, args.export_dir.resolve(strict=True),
            args.content_dir.resolve(strict=True) if args.content_dir else None, args.environment)
