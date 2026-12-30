"""Import UE Viewer's existing export and UAssetAPI sprite metadata into Godot.

python3 tools/import_octopath_library.py EXPORT_DIRECTORY SPRITES_JSONL [UNPACKED_DIRECTORY] [LOCAL_GAME_DIRECTORY]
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
SOURCE = Path(sys.argv[1]).resolve()
OUTPUT = ROOT / "assets/octopath"
OUTPUT.mkdir(parents=True, exist_ok=True)
report = {"models": [], "animations": [], "textures": [], "issues": []}
for argument, folder in [(3, "native"), (4, "native-local")]:
    if len(sys.argv) > argument:
        native_root = Path(sys.argv[argument]).resolve()
        for path in native_root.rglob("*"):
            if path.suffix.lower() in {".ttf", ".otf", ".png", ".jpg", ".jpeg", ".wav", ".ogg"}:
                target = OUTPUT / folder / path.relative_to(native_root)
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(path, target)
report["native"] = [path.relative_to(OUTPUT).as_posix() for folder in ["native", "native-local"] for path in sorted((OUTPUT / folder).rglob("*")) if path.is_file() and path.suffix != ".import"]
files = list(SOURCE.rglob("*"))
reference_file = SOURCE / "mesh-materials.json"
mesh_materials = json.loads(reference_file.read_text()) if reference_file.exists() else {}
textures = defaultdict(list)
materials = defaultdict(list)
for path in files:
    if path.suffix in {".png", ".hdr", ".wav", ".ogg"}:
        target = OUTPUT / path.relative_to(SOURCE)
        target.parent.mkdir(parents=True, exist_ok=True)
        if not target.exists() or target.stat().st_mtime_ns != path.stat().st_mtime_ns or target.stat().st_size != path.stat().st_size:
            shutil.copy2(path, target)
        if path.suffix in {".png", ".hdr"}:
            textures[path.stem].append(path)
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
    for key in ["BlendMode", "TwoSided", "OpacityMaskClipValue"]:
        override = re.search(r"bOverride_" + key + r" = (\w+)", text)
        match = re.search(r"^\s*" + key + r" = ([^\n]+)", text, re.M)
        if match and (not parent or override and override[1] == "true"):
            inherited[key] = match[1].strip()
    return inherited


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

(OUTPUT / "conversion-report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n")
print({key: len(value) for key, value in report.items()})
print(Counter(item["kind"] for item in report["issues"]))
