"""Import UE Viewer's existing export and UAssetAPI sprite metadata into Godot.

python3 tools/import_octopath_library.py EXPORT_DIRECTORY SPRITES_JSONL [UNPACKED_DIRECTORY] [LOCAL_GAME_DIRECTORY]
Add --recover-models to revisit failed models and retain incomplete geometry
with explicit material coverage in recovered_models/manifest.json.
Only portable data is converted. Unsupported assets are recorded, not fabricated.
"""

import json
import os
from pathlib import Path
import re
import shutil
import struct
import sys
from collections import Counter, defaultdict

ROOT = Path(__file__).resolve().parents[1]
RECOVER_MODELS = "--recover-models" in sys.argv
if RECOVER_MODELS:
    if sys.argv.count("--recover-models") != 1:
        raise ValueError("Use --recover-models once")
    sys.argv.remove("--recover-models")
    if len(sys.argv) > 3:
        raise ValueError("Recovery accepts EXPORT_DIRECTORY and an optional unused metadata argument")
SOURCE = Path(sys.argv[1]).resolve()
OUTPUT = ROOT / "assets/octopath"
OUTPUT.mkdir(parents=True, exist_ok=True)
report = json.loads((OUTPUT / "conversion-report.json").read_text()) if RECOVER_MODELS else {"models": [], "animations": [], "textures": [], "issues": []}
pending = {item["source"] for item in report["issues"] if item["kind"] == "model"}
if RECOVER_MODELS:
    pending.update(entry["source"] for entry in report.get("model_recovery", []))
recovered = []
for argument, folder in [(3, "native"), (4, "native-local")]:
    if len(sys.argv) > argument:
        native_root = Path(sys.argv[argument]).resolve()
        for path in native_root.rglob("*"):
            if path.suffix.lower() in {".ttf", ".otf", ".png", ".jpg", ".jpeg", ".wav", ".ogg"}:
                target = OUTPUT / folder / path.relative_to(native_root)
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(path, target)
if not RECOVER_MODELS:
    report["native"] = [path.relative_to(OUTPUT).as_posix() for folder in ["native", "native-local"] for path in sorted((OUTPUT / folder).rglob("*")) if path.is_file() and path.suffix != ".import"]
files = list(SOURCE.rglob("*"))
reference_file = SOURCE / "mesh-materials.json"
mesh_materials = json.loads(reference_file.read_text()) if reference_file.exists() else {}
recovery_references = OUTPUT / "recovered_models/source-material-references.json"
if RECOVER_MODELS and recovery_references.exists():
    for source, references in json.loads(recovery_references.read_text()).items():
        mesh_materials.setdefault(source, references)
textures = defaultdict(list)
materials = defaultdict(list)
for path in files:
    if path.suffix in {".png", ".hdr", ".wav", ".ogg"}:
        target = OUTPUT / path.relative_to(SOURCE)
        target.parent.mkdir(parents=True, exist_ok=True)
        if not RECOVER_MODELS and (not target.exists() or target.stat().st_mtime_ns != path.stat().st_mtime_ns or target.stat().st_size != path.stat().st_size):
            shutil.copy2(path, target)
        if path.suffix in {".png", ".hdr"}:
            textures[path.stem].append(path)
            if not RECOVER_MODELS:
                report["textures"].append(path.relative_to(SOURCE).as_posix())
    elif path.suffix == ".mat":
        materials[path.stem].append(path)


def resolve(candidates, name):
    matches = candidates.get(name, [])
    if len(matches) > 1 and len({path.read_bytes() for path in matches}) == 1:
        return matches[0]
    if len(matches) != 1:
        raise ValueError(f"Reference {name}: {len(matches)} candidates")
    return matches[0]


def native_path(reference, suffix):
    package = reference.rsplit(".", 1)[0]
    package = package.removeprefix("Octopath_Traveler2/Content/").removeprefix("Engine/Content/")
    return SOURCE / (package + suffix)


def parameter_blocks(text, section):
    """Read the balanced entry blocks emitted by UE Viewer's text exporter."""
    for match in re.finditer(re.escape(section) + r"\[\d+\] =\s*\{", text):
        start = match.end()
        depth, end = 1, start
        while depth and end < len(text):
            depth += (text[end] == "{") - (text[end] == "}")
            end += 1
        block = text[start:end - 1]
        if section + "[" not in block:
            yield block


def properties(path, seen=None):
    seen = set() if seen is None else seen
    if path in seen:
        raise ValueError(f"Material parent cycle: {path}")
    seen.add(path)
    text = path.with_suffix(".props.txt").read_text()
    parent = re.search(r"^Parent = \w+'([^']+)'", text, re.M)
    inherited = {}
    if parent:
        name = parent[1].rsplit(".", 1)[-1]
        parent_path = native_path(parent[1], ".mat")
        inherited = properties(parent_path if parent_path.is_file() else resolve(materials, name), seen)
    if RECOVER_MODELS:
        inherited["References"] = inherited.get("References", []) + re.findall(r"Texture2D'([^']+)'", text)
        parameters = dict(inherited.get("TextureParameters", {}))
        for reference, name in re.findall(r"Texture = Texture2D'([^']+)'\s+Name = (\w+)", text):
            parameters[name] = reference
        for block in parameter_blocks(text, "TextureParameterValues"):
            info = re.search(r"ParameterInfo = \{([^}]*)\}", block)
            value = re.search(r"ParameterValue = ([^\n]+)", block)
            if not info or not value:
                continue
            name = re.search(r'Name=("[^\"]*"|[^,}\s]+)', info[1])
            if not name:
                raise ValueError("Unnamed texture parameter in " + str(path.relative_to(SOURCE)))
            if "Association=" in info[1] or "Index=" in info[1]:
                raise ValueError("Layer-specific texture parameter requires explicit mapping")
            texture = re.fullmatch(r"Texture2D'([^']+)'", value[1].strip())
            parameters[name[1].strip('"')] = texture[1] if texture else None
        inherited["TextureParameters"] = parameters
        scalars = dict(inherited.get("ScalarParameters", {}))
        for block in parameter_blocks(text, "CollectedScalarParameters"):
            value = re.search(r"Value=([^,}\s]+), Name=(\w+)", block)
            if value:
                scalars[value[2]] = float(value[1])
        for block in parameter_blocks(text, "ScalarParameterValues"):
            name = re.search(r"ParameterInfo = \{ Name=(\w+) \}", block)
            value = re.search(r"ParameterValue = ([^\n]+)", block)
            if name and value:
                scalars[name[1]] = float(value[1])
        inherited["ScalarParameters"] = scalars
        switches = dict(inherited.get("StaticSwitches", {}))
        for enabled, name in re.findall(r"StaticSwitchParameters\[\d+\] =\s*\{\s*Value = (true|false)\s+ParameterInfo = \{ Name=(\w+)[^}]*\}\s+bOverride = true", text):
            switches[name] = enabled == "true"
        inherited["StaticSwitches"] = switches
    for key in ["BlendMode", "TwoSided", "OpacityMaskClipValue"]:
        override = re.search(r"bOverride_" + key + r" = (\w+)", text)
        match = re.search(r"^\s*" + key + r" = ([^\n]+)", text, re.M)
        if match and (not parent or override and override[1] == "true"):
            inherited[key] = match[1].strip()
    return inherited


def recover_material(material, path, relative):
    reference = mesh_materials.get(relative.as_posix(), {}).get(material["name"])
    source = SOURCE / reference if reference else resolve(materials, material["name"])
    native = properties(source)
    mapping = dict(line.split("=", 1) for line in source.read_text().splitlines() if "=" in line)
    parameters = native.get("TextureParameters", {})
    texture_name = mapping.get("Diffuse")
    limits = []
    if texture_name:
        active = [ref for ref in parameters.values() if ref and ref.rsplit(".", 1)[-1] == texture_name]
        color_roles = {"BaseTexture", "ColorMap", "GrdV1_Texture_cl", "DiffuseTexture", "Diffuse", "Albedo"}
        if not active and any(parameters.get(role, "absent") is None for role in color_roles):
            raise ValueError("Diffuse cannot be resolved after a texture override was cleared")
        candidates = active or [ref for ref in native["References"] if ref.rsplit(".", 1)[-1] == texture_name]
        exact = set(native_path(ref, ".png") for ref in candidates)
        if len(exact) > 1:
            raise ValueError("Ambiguous active diffuse reference: " + texture_name)
        diffuse = next(iter(exact)) if exact else resolve(textures, texture_name)
    elif "BaseTexture" in parameters:
        if parameters.get("OpacityTexture") is not None and native.get("StaticSwitches", {}).get("OpacityTexture_Switch") is not False:
            raise ValueError("Separate opacity texture requires a material graph conversion")
        if parameters["BaseTexture"] is None:
            raise ValueError("BaseTexture explicitly cleared in source material")
        diffuse = native_path(parameters["BaseTexture"], ".png")
        limits.append("Static BaseTexture only; particle UV tiling, animation, distortion and refraction are not transferred")
        if "Translucent" in native.get("BlendMode", ""):
            raise ValueError("Translucent effect requires opacity/distortion shader, not just BaseTexture")
    elif "GrdV1_Texture_cl" in parameters:
        if parameters.get("GrdV2_Texture_cl", parameters["GrdV1_Texture_cl"]) != parameters["GrdV1_Texture_cl"]:
            raise ValueError("Different ground color layers require the original blend/weight data")
        if parameters["GrdV1_Texture_cl"] is None:
            raise ValueError("Ground color texture explicitly cleared")
        diffuse = native_path(parameters["GrdV1_Texture_cl"], ".png")
        limits.append("Ground color retained on exported mesh UVs; Unreal world projection, dithering and dissolve are not transferred")
    else:
        raise ValueError("No source diffuse/color texture; shader-only material cannot be inferred")
    if not diffuse.is_file() or not (OUTPUT / diffuse.relative_to(SOURCE)).is_file():
        raise ValueError("Missing referenced texture: " + str(diffuse.relative_to(SOURCE)))
    blend = native.get("BlendMode", "BLEND_Opaque")
    if any(mode in blend for mode in ["Additive", "Modulate", "AlphaComposite"]):
        raise ValueError("Unsupported shader blend: " + blend)
    return diffuse, native, limits


if RECOVER_MODELS:
    absent = [source for source in sorted(pending) if not (SOURCE / source).is_file()]
    if absent:
        raise ValueError("Missing recovery source files: " + ", ".join(absent))
    for path in sorted(SOURCE / source for source in pending):
        relative = path.relative_to(SOURCE)
        target = OUTPUT / "recovered_models" / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        document = json.loads(path.read_text())
        original_materials = document.get("materials", [])
        used_materials = {primitive["material"] for mesh in document["meshes"] for primitive in mesh["primitives"] if "material" in primitive}
        if any(not isinstance(index, int) or not 0 <= index < len(original_materials) for index in used_materials):
            raise ValueError("Invalid source material index: " + relative.as_posix())
        document["images"], document["textures"] = [], []
        material_list, remap, missing, limitations = [], {}, [], []
        for index, original in enumerate(original_materials):
            if index not in used_materials:
                continue
            try:
                if not original.get("name"):
                    raise ValueError("Unnamed source material")
                diffuse, native, limits = recover_material(original, path, relative)
                image_index = len(document["images"])
                texture_index = len(document["textures"])
                texture = OUTPUT / diffuse.relative_to(SOURCE)
                document["images"].append({"uri": os.path.relpath(texture, target.parent)})
                document["textures"].append({"source": image_index})
                texcoord = original.get("pbrMetallicRoughness", {}).get("baseColorTexture", {}).get("texCoord", 0)
                material = {"name": original["name"], "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "baseColorTexture": {"index": texture_index, "texCoord": texcoord}, "metallicFactor": 0, "roughnessFactor": 0.85}}
                blend = native.get("BlendMode", "BLEND_Opaque")
                material["alphaMode"] = "MASK" if "Masked" in blend else "BLEND" if "Translucent" in blend else "OPAQUE"
                material["doubleSided"] = native.get("TwoSided") == "true"
                if material["alphaMode"] == "MASK":
                    material["alphaCutoff"] = float(native.get("OpacityMaskClipValue", "0.333"))
                remap[index] = len(material_list)
                material_list.append(material)
                limitations.extend(limits)
            except (ValueError, KeyError, OSError) as error:
                missing.append({"material": original.get("name", f"material_{index}"), "reason": str(error).replace(str(SOURCE) + "/", "")})
        for mesh in document["meshes"]:
            for primitive in mesh["primitives"]:
                original_index = primitive.pop("material", None)
                if original_index in remap:
                    primitive["material"] = remap[original_index]
        if material_list:
            document["materials"] = material_list
        else:
            document.pop("materials", None)
            document.pop("images", None)
            document.pop("textures", None)
        for buffer in document.get("buffers", []):
            target_buffer = target.parent / buffer["uri"]
            target_buffer.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(path.parent / buffer["uri"], target_buffer)
        coverage = "textured" if material_list and not missing else "partial_materials" if material_list else "geometry_only"
        extras = document.get("extras", {})
        if not isinstance(extras, dict):
            extras = {"source_extras": extras}
        extras.update({"source": relative.as_posix(), "coverage": coverage, "missing_materials": missing, "limitations": sorted(set(limitations))})
        document["extras"] = extras
        target.write_text(json.dumps(document, separators=(",", ":")) + "\n")
        entry = {"source": relative.as_posix(), "file": target.relative_to(OUTPUT).as_posix(), "coverage": coverage, "materials_recovered": len(material_list), "missing_materials": missing, "limitations": sorted(set(limitations))}
        recovered.append(entry)
    report["models"] = [path for path in report["models"] if not path.startswith("recovered_models/")]
    report["issues"] = [issue for issue in report["issues"] if issue["kind"] != "model"]
    for entry in recovered:
        if entry["coverage"] == "textured" and entry["file"] not in report["models"]:
            report["models"].append(entry["file"])
        else:
            report["issues"].append({"source": entry["source"], "kind": "model", "reason": "; ".join(item["material"] + ": " + item["reason"] for item in entry["missing_materials"]), "recovered_geometry": entry["file"]})
    report["model_recovery"] = recovered
    (OUTPUT / "conversion-report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n")
    (OUTPUT / "recovered_models/manifest.json").write_text(json.dumps(recovered, ensure_ascii=False, indent=2) + "\n")
    recovery_references.write_text(json.dumps({source: mesh_materials.get(source, {}) for source in sorted(pending)}, indent=2) + "\n")
    print("Recovery:", dict(Counter(entry["coverage"] for entry in recovered)))
    sys.exit(0)


for path in sorted(p for p in files if p.suffix == ".gltf"):
    relative = path.relative_to(SOURCE)
    try:
        doc = json.loads(path.read_text())
        doc["images"], doc["textures"] = [], []
        for mat in doc.get("materials", []):
            reference = mesh_materials.get(relative.as_posix(), {}).get(mat["name"])
            material = SOURCE / reference if reference else resolve(materials, mat["name"])
            mapping = dict(line.split("=", 1) for line in material.read_text().splitlines() if "=" in line)
            if "Diffuse" not in mapping:
                raise ValueError(f"Material {mat['name']} has no exported diffuse texture")
            references = re.findall(r"Texture2D'([^']+)'", material.with_suffix(".props.txt").read_text())
            exact = [native_path(ref, ".png") for ref in references if ref.rsplit(".", 1)[-1] == mapping["Diffuse"]]
            diffuse = exact[0] if len(exact) == 1 and exact[0].is_file() else resolve(textures, mapping["Diffuse"])
            index = len(doc["images"])
            doc["images"].append({"uri": os.path.relpath(diffuse, path.parent)})
            doc["textures"].append({"source": index})
            pbr = mat.setdefault("pbrMetallicRoughness", {})
            pbr.update(baseColorTexture={"index": index}, baseColorFactor=[1, 1, 1, 1], metallicFactor=0, roughnessFactor=0.85)
            native = properties(material)
            blend = native.get("BlendMode", "BLEND_Opaque")
            mat["alphaMode"] = "MASK" if "Masked" in blend else "BLEND" if "Translucent" in blend else "OPAQUE"
            if any(mode in blend for mode in ["Additive", "Modulate", "AlphaComposite"]):
                raise ValueError(f"Material {mat['name']}: unsupported {blend}")
            mat["doubleSided"] = native.get("TwoSided") == "true"
            if mat["alphaMode"] == "MASK":
                mat["alphaCutoff"] = float(native.get("OpacityMaskClipValue", "0.333"))
        target = OUTPUT / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        for buffer in doc.get("buffers", []):
            source_buffer = path.parent / buffer["uri"]
            target_buffer = target.parent / buffer["uri"]
            if not target_buffer.exists() or target_buffer.stat().st_mtime_ns != source_buffer.stat().st_mtime_ns:
                shutil.copy2(source_buffer, target_buffer)
        contents = json.dumps(doc, separators=(",", ":")) + "\n"
        if not target.exists() or target.read_text() != contents:
            target.write_text(contents)
        report["models"].append(relative.as_posix())
    except (ValueError, KeyError, OSError) as error:
        report["issues"].append({"source": relative.as_posix(), "reason": str(error), "kind": "model"})


def reference(record, index):
    if index >= 0:
        raise ValueError("Local/null reference is not a portable external asset")
    entry = record["imports"][-index - 1]
    while entry["outer"] < 0:
        entry = record["imports"][-entry["outer"] - 1]
    if not entry["name"].startswith("/Game/"):
        raise ValueError("Non-game sprite reference: " + entry["name"])
    return entry["name"].removeprefix("/Game/")


def vector(value):
    while isinstance(value, list):
        value = value[0]
    return value


sprites, clips = {}, []
with Path(sys.argv[2]).open() as source:
    for line in source:
        record = json.loads(line)
        if record["kind"] == "PaperSprite":
            sprites[record["path"].removesuffix(".uasset")] = record
        else:
            clips.append(record)

for clip in clips:
    try:
        props = clip["properties"]
        frames = []
        for frame in props["KeyFrames"]:
            # UAssetAPI records struct arrays as ordered property values.
            # Sprite and FrameRun are retained by the metadata exporter.
            if not isinstance(frame, dict):
                raise ValueError("Sprite keyframe metadata needs named struct fields")
            if int(frame.get("Sprite", 0)) == 0:
                frames.append({"blank": True, "duration": int(frame.get("FrameRun", 1))})
                continue
            sprite = sprites[reference(clip, int(frame["Sprite"]))]
            data = sprite["properties"]
            uv = vector(data.get("BakedSourceUV", {"X": 0, "Y": 0}))
            size = vector(data["BakedSourceDimension"])
            texture = reference(sprite, int(data["BakedSourceTexture"])) + ".png"
            if not (OUTPUT / texture).is_file():
                raise ValueError("Sprite atlas missing: " + texture)
            with (OUTPUT / texture).open("rb") as image:
                width, height = struct.unpack(">II", image.read(24)[16:24])
            if float(uv["X"]) < 0 or float(uv["Y"]) < 0 or float(uv["X"]) + float(size["X"]) > width or float(uv["Y"]) + float(size["Y"]) > height:
                raise ValueError(f"Sprite atlas is {width}x{height}, smaller than source frame: {texture}")
            scale = float(data.get("PixelsPerUnrealUnit", 1))
            points = [vector(point) for point in data["BakedRenderData"]]
            left = min(float(point["X"]) for point in points) * scale
            top = -max(float(point["Y"]) for point in points) * scale
            frames.append({"texture": texture, "uv": uv, "size": size, "left": left, "top": top, "duration": int(frame.get("FrameRun", 1)), "scale": scale})
        visible = [frame for frame in frames if not frame.get("blank")]
        if not visible:
            raise ValueError("Empty flipbook")
        left = min(f["left"] for f in visible)
        top = min(f["top"] for f in visible)
        right = max(f["left"] + float(f["size"]["X"]) for f in visible)
        bottom = max(f["top"] + float(f["size"]["Y"]) for f in visible)
        unique = list(dict.fromkeys(f["texture"] for f in visible))
        lines = [f'[gd_resource type="SpriteFrames" load_steps={len(unique)+len(visible)+1} format=3]']
        for i, texture in enumerate(unique):
            lines.append(f'[ext_resource type="Texture2D" path="res://assets/octopath/{texture}" id="t{i}"]')
        for i, frame in enumerate(frames):
            if frame.get("blank"):
                continue
            uv, size = frame["uv"], frame["size"]
            lines.append(f'[sub_resource type="AtlasTexture" id="f{i}"]\natlas = ExtResource("t{unique.index(frame["texture"])}")\nregion = Rect2({float(uv["X"])}, {float(uv["Y"])}, {float(size["X"])}, {float(size["Y"])})\nmargin = Rect2({frame["left"]-left}, {frame["top"]-top}, {right-left-float(size["X"])}, {bottom-top-float(size["Y"])})')
        entries = []
        for i, frame in enumerate(frames):
            texture = "null" if frame.get("blank") else f'SubResource("f{i}")'
            entries.append(f'{{"duration": {frame["duration"]}.0, "texture": {texture}}}')
        fps = float(props.get("FramesPerSecond", 15))
        lines.append('[resource]\nanimations = [{"name": &"default", "loop": true, "speed": '+str(fps)+', "frames": ['+",\n".join(entries)+']}]')
        relative = Path(clip["path"]).with_suffix(".tres")
        target = OUTPUT / "animations" / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text("\n\n".join(lines) + "\n")
        resource = target.relative_to(ROOT).as_posix()
        target.with_suffix(".tscn").write_text(f'[gd_scene load_steps=2 format=3]\n\n[ext_resource type="SpriteFrames" path="res://{resource}" id="frames"]\n\n[node name="Sprite" type="AnimatedSprite3D"]\nsprite_frames = ExtResource("frames")\nanimation = &"default"\nbillboard = 1\ntexture_filter = 0\npixel_size = {0.01 / visible[0]["scale"]}\noffset = Vector2({(right+left)/2}, {-(bottom+top)/2})\n')
        report["animations"].append(relative.as_posix())
    except (ValueError, KeyError, TypeError, IndexError) as error:
        report["issues"].append({"source": clip["path"], "reason": str(error), "kind": "animation"})

recovery_manifest = OUTPUT / "recovered_models/manifest.json"
if recovery_manifest.exists():
    entries = json.loads(recovery_manifest.read_text())
    base_models = set(report["models"])
    sources = {entry["source"] for entry in entries}
    report["issues"] = [issue for issue in report["issues"] if issue["kind"] != "model" or issue["source"] not in sources]
    for entry in entries:
        exists = (OUTPUT / entry["file"]).is_file()
        if entry["coverage"] == "textured" and exists:
            report["models"].append(entry["file"])
        elif entry["source"] not in base_models and not exists:
            report["issues"].append({"source": entry["source"], "kind": "model", "reason": "Recovered output file is missing: " + entry["file"]})
        elif entry["source"] not in base_models and entry["missing_materials"]:
            report["issues"].append({"source": entry["source"], "kind": "model", "reason": "; ".join(item["material"] + ": " + item["reason"] for item in entry["missing_materials"]), "recovered_geometry": entry["file"]})
    report["model_recovery"] = entries
(OUTPUT / "conversion-report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n")
print({key: len(value) for key, value in report.items()})
print(Counter(item["kind"] for item in report["issues"]))
