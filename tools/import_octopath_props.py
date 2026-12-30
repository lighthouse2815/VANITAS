"""Convert an existing UE Viewer visual export into Godot-ready GLB props.

blender --background --factory-startup --python-exit-code 1 \
    --python tools/import_octopath_props.py -- /path/to/umodel/export

Input: glTF meshes, PNG textures and .mat texture mappings from UE Viewer.
This script does not extract archives, decrypt files or process audio.
"""

import json
from math import pi
from pathlib import Path
import sys
import tempfile

import bpy
from mathutils import Matrix

ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
OUTPUT = ROOT / "assets/models/octopath_props"
OUTPUT.mkdir(parents=True, exist_ok=True)
textures = {path.stem: path for path in SOURCE.rglob("*.png")}
materials = {
    path.stem: dict(line.split("=", 1) for line in path.read_text().splitlines() if "=" in line)
    for path in SOURCE.rglob("*.mat")
}
manifest = []

for source in sorted(SOURCE.rglob("*.gltf")):
    document = json.loads(source.read_text())
    # Resolve the exported .mat references before Blender packs the GLB.
    document["images"] = []
    document["textures"] = []
    document["samplers"] = [{"magFilter": 9728, "minFilter": 9984}]
    used_textures = set()
    for material in document.get("materials", []):
        mapping = materials[material["name"]]
        diffuse = textures[mapping["Diffuse"]]
        index = len(document["images"])
        document["images"].append({"uri": str(diffuse)})
        document["textures"].append({"source": index, "sampler": 0})
        material["pbrMetallicRoughness"] = {
            "baseColorFactor": [1, 1, 1, 1],
            "baseColorTexture": {"index": index},
            "metallicFactor": 0,
            "roughnessFactor": 0.85,
        }
        material["doubleSided"] = True
        # Solid props also store non-opacity data in their diffuse alpha.
        cutout = "Flower" in material["name"] or source.stem == "EnvObjMD_Lamp_A_Lamp_A"
        material["alphaMode"] = "MASK" if cutout else "OPAQUE"
        if cutout:
            material["alphaCutoff"] = 0.5
        used_textures.add(diffuse.name)
    for buffer in document["buffers"]:
        buffer["uri"] = str(source.parent / buffer["uri"])

    bpy.ops.wm.read_factory_settings(use_empty=True)
    with tempfile.TemporaryDirectory(prefix="vanitas-prop-") as temporary:
        prepared = Path(temporary) / source.name
        prepared.write_text(json.dumps(document))
        bpy.ops.import_scene.gltf(filepath=str(prepared))
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    if not meshes:
        raise ValueError(f"No mesh in {source}")
    # Vertical flower cards face Unreal's X axis; face Godot's camera axis.
    if "Flower" in source.stem and "Leaf" not in source.stem:
        for obj in meshes:
            obj.matrix_world = Matrix.Rotation(pi / 2, 4, "Z") @ obj.matrix_world
    target = OUTPUT / (source.stem + ".glb")
    bpy.ops.export_scene.gltf(filepath=str(target), export_format="GLB")
    manifest.append({
        "file": target.name,
        "source": source.relative_to(SOURCE).as_posix(),
        "textures": sorted(used_textures),
    })

(OUTPUT / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
print(f"Converted {len(manifest)} visual props to {OUTPUT}")
