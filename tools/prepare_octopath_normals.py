"""Prepare normal-map upgrades in a new, review-only proposal.

python3 tools/prepare_octopath_normals.py EXPORT_DIRECTORY PROPOSAL_DIRECTORY
Then run tools/build_octopath_materials.gd to save native textures and scenes.
"""

import ast
from collections import Counter, defaultdict
from functools import lru_cache
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path(sys.argv[1]).resolve()
OUTPUT = Path(sys.argv[2]).resolve()
if not OUTPUT.is_relative_to(ROOT / "art_source/proposals") or OUTPUT.exists():
    raise ValueError("Choose a new directory under art_source/proposals; existing proposals are never overwritten")

# Reuse the existing inheritance/reference parser without running import jobs.
parser = ROOT / "tools/import_octopath_library.py"
definitions = ast.Module(body=[node for node in ast.parse(parser.read_text()).body if isinstance(node, ast.FunctionDef) and node.name in {"resolve", "native_path", "parameter_blocks", "properties"}], type_ignores=[])
materials = defaultdict(list)
for path in SOURCE.rglob("*.mat"):
    materials[path.stem].append(path)
namespace = {"re": re, "SOURCE": SOURCE, "RECOVER_MODELS": True, "materials": materials}
exec(compile(definitions, str(parser), "exec"), namespace)
properties = lru_cache(None)(namespace["properties"])
references = json.loads((SOURCE / "mesh-materials.json").read_text())
report = json.loads((ROOT / "assets/octopath/conversion-report.json").read_text())
for source, refs in json.loads((ROOT / "assets/octopath/recovered_models/source-material-references.json").read_text()).items():
    references.setdefault(source, refs)

specs, models, pending, textures = {}, [], [], {}
# These masters use a single NormalMap on mesh UV0. Layered/world-projected,
# snow, foliage, spline, displacement and FX masters need separate conversion.
masters = {"EnvObjMM_Object", "EnvObjMM_Object_FullyRough", "EnvObjMM_Object_Gradient", "EnvObjMM_Object_Gradient_FullyRough", "EnvObjMM_Object_Dither", "EnvObjMM_Object_Gradient_Dither", "EnvObjMM_Object_GradientDither", "EnvObjMM_Object_TimeZoneLight", "EnvObjMM_Object_TimeZoneLight_Dither", "EnvBdgMM_Outdoor", "EnvBdgMM_Anim_Door_Masked"}


def resource(path):
    return "res://" + path.relative_to(ROOT).as_posix()


def prepare_normal(reference):
    source = ROOT / "assets/octopath" / namespace["native_path"](reference, ".png").relative_to(SOURCE)
    if not source.is_file():
        raise ValueError("Missing referenced normal texture")
    relative = source.relative_to(ROOT / "assets/octopath")
    target = OUTPUT / "textures" / relative.with_suffix(".ctex")
    textures[relative.as_posix()] = (source, target)
    return resource(target.with_suffix(".res"))


for model_file in report["models"]:
    source_file = model_file.removeprefix("recovered_models/")
    model_path = ROOT / "assets/octopath" / model_file
    document = json.loads(model_path.read_text())
    bindings, unresolved = [], []
    for mesh in document["meshes"]:
        for surface, primitive in enumerate(mesh["primitives"]):
            material = document["materials"][primitive["material"]]
            name = material["name"]
            try:
                ref = references.get(source_file, {}).get(name)
                path = SOURCE / ref if ref else namespace["resolve"](materials, name)
                text = path.with_suffix(".props.txt").read_text()
                parent = re.search(r"^Parent = \w+'([^']+)'", text, re.M)
                if not parent or parent[1].rsplit(".", 1)[-1] not in masters:
                    raise ValueError("Master requires a separate graph/UV conversion")
                native = properties(path)
                normal = native["TextureParameters"].get("NormalMap")
                if not normal:
                    raise ValueError("NormalMap absent or explicitly cleared")
                attrs = primitive["attributes"]
                if not all(key in attrs for key in ["NORMAL", "TANGENT", "TEXCOORD_0"]):
                    raise ValueError("Normal mapping requires source normals, tangents and UV0")
                albedo = material["pbrMetallicRoughness"]["baseColorTexture"]
                if albedo.get("texCoord", 0) != 0:
                    raise ValueError("Non-default albedo UV set needs explicit normal UV mapping")
                image = document["images"][document["textures"][albedo["index"]]["source"]]
                color = (model_path.parent / image["uri"]).resolve()
                active_color = native["TextureParameters"].get("ColorMap")
                if not active_color or (ROOT / "assets/octopath" / namespace["native_path"](active_color, ".png").relative_to(SOURCE)).resolve() != color:
                    raise ValueError("Active source ColorMap differs from converted material")
                scale = native.get("ScalarParameters", {}).get("NormalIntensity")
                if scale is None or not 0.0 <= scale <= 16.0:
                    raise ValueError("Missing or unsupported source NormalIntensity")
                normal_path = prepare_normal(normal)
                signature = {"material": material, "albedo": resource(color), "normal": normal_path, "scale": scale}
                key = name + "_" + hashlib.sha256(json.dumps(signature, sort_keys=True).encode()).hexdigest()[:12]
                binding = {"mesh": mesh["name"], "surface": surface, "expected_surfaces": len(mesh["primitives"]), "material": key, "source_material": name, "imported_material": name.removesuffix("_Alpha")}
                specs.setdefault(key, {"kind": "normal", "base_scene": resource(model_path), "binding": binding, "albedo": resource(color), "normal": normal_path, "normal_scale": scale, "source": path.relative_to(SOURCE).as_posix(), "unmapped_mask": native["TextureParameters"].get("MaskMap")})
                bindings.append(binding)
            except (ValueError, KeyError, OSError) as error:
                issue = {"source": source_file, "mesh": mesh["name"], "surface": surface, "material": name, "reason": str(error).replace(str(SOURCE) + "/", "")}
                pending.append(issue)
                unresolved.append(issue)
    if bindings:
        models.append({"source": source_file, "model": resource(model_path), "bindings": bindings, "unresolved": unresolved})

OUTPUT.mkdir(parents=True)
normal_imports = []
# art_source is intentionally ignored by the game's editor scan. Use Godot's
# own importer in a temporary project, then retain its portable lossless CTEX.
# PNG bytes stay unchanged; no game texture or .import setting is modified.
with tempfile.TemporaryDirectory(prefix="vanitas-normal-import-") as temporary:
    workspace = Path(temporary)
    (workspace / "project.godot").write_text('config_version=5\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
    for relative, (source, target) in textures.items():
        image = workspace / "textures" / relative
        image.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, image)
        image.with_suffix(".png.import").write_text('[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\ncompress/mode=0\ncompress/normal_map=1\nmipmaps/generate=true\nprocess/normal_map_invert_y=true\ndetect_3d/compress_to=0\n')
    result = subprocess.run(["godot", "--headless", "--editor", "--path", str(workspace), "--import"], capture_output=True, text=True, timeout=240)
    if result.returncode or "ERROR:" in result.stdout + result.stderr:
        raise RuntimeError("Godot normal texture import failed: " + (result.stdout + result.stderr)[-3000:])
    for relative, (source, target) in textures.items():
        image = workspace / "textures" / relative
        settings = image.with_suffix(".png.import").read_text()
        imported_path = re.search(r'^path="res://([^\"]+)"', settings, re.M)
        if not imported_path or "process/normal_map_invert_y=true" not in settings:
            raise ValueError("Normal texture import settings were not retained")
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(workspace / imported_path[1], target)
        normal_imports.append({"source": resource(source), "source_sha256": hashlib.sha256(source.read_bytes()).hexdigest(), "imported": resource(target), "texture": resource(target.with_suffix(".res")), "imported_sha256": hashlib.sha256(target.read_bytes()).hexdigest(), "invert_y": True, "mipmaps": True, "compression": "lossless"})

examples = ["EnvObjMD_Barrel_A_Back.gltf", "EnvObjMD_Box_A.gltf", "EnvObjMD_Flower_C_Wallplanter_Red.gltf", "EnvObjMD_Lamppost_A.gltf", "EnvObjMD_Lamp_Wall_A.gltf", "EnvObjMD_Fountain_A.gltf", "EnvObjMD_Bench_A.gltf", "EnvObjMD_Chair_A.gltf", "EnvBdgMD_City_A_Door_A.gltf"]
plan = {"status": "CHỜ NGƯỜI DÙNG DUYỆT", "materials": specs, "models": models, "pending": pending, "source_recovery_unchanged": True, "normal_textures": len(textures), "normal_imports": normal_imports, "gallery_limit": 49, "examples": examples, "compare_original": True, "limitations": ["Only single NormalMap on mesh UV0; original material settings are duplicated", "No guessed MaskMap channels, emission, roughness, metallic or ambient occlusion", "No restoration of gradients, dither, day/night lights, geometry deformation or original Unreal shading"]}
(OUTPUT / "plan.json").write_text(json.dumps(plan, ensure_ascii=False, indent=2) + "\n")
print("Normal-map proposal:", len(models), "models,", len(specs), "materials,", len(textures), "normal textures")
print("Deferred surfaces:", dict(Counter(item["reason"] for item in pending)))
