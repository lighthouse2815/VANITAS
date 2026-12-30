"""Prepare a reviewable Godot adaptation plan from existing Octopath exports.

python3 tools/prepare_octopath_materials.py EXPORT_DIRECTORY [PROPOSAL_DIRECTORY]
No textures, original meshes, or source-recovery classifications are changed.
"""

import ast
from collections import Counter, defaultdict
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path(sys.argv[1]).resolve()
OUTPUT = Path(sys.argv[2]).resolve() if len(sys.argv) > 2 else ROOT / "art_source/proposals/octopath-materials-v1"
if not OUTPUT.is_relative_to(ROOT / "art_source/proposals"):
    raise ValueError("Prepare materials in art_source/proposals for review")
OUTPUT.mkdir(parents=True, exist_ok=True)
if (OUTPUT / "plan.json").exists():
    raise ValueError("Proposal already exists; choose a new proposal directory")
(OUTPUT / ".gdignore").touch()

# Reuse the existing export parser without running its import jobs, following
# the same AST-based reuse convention as tools/build_cathedral_court.py.
parser = ROOT / "tools/import_octopath_library.py"
definitions = ast.Module(body=[node for node in ast.parse(parser.read_text()).body if isinstance(node, ast.FunctionDef) and node.name in {"resolve", "native_path", "parameter_blocks", "properties"}], type_ignores=[])
materials = defaultdict(list)
for path in SOURCE.rglob("*.mat"):
    materials[path.stem].append(path)
namespace = {"re": re, "SOURCE": SOURCE, "RECOVER_MODELS": True, "materials": materials}
exec(compile(definitions, str(parser), "exec"), namespace)
properties = namespace["properties"]
native_path = namespace["native_path"]
entries = json.loads((ROOT / "assets/octopath/recovered_models/manifest.json").read_text())
references = json.loads((ROOT / "assets/octopath/recovered_models/source-material-references.json").read_text())
specs, models, pending = {}, [], []


def texture(reference):
    path = ROOT / "assets/octopath" / native_path(reference, ".png").relative_to(SOURCE)
    if not path.is_file():
        raise ValueError("Missing texture: " + str(path.relative_to(ROOT)))
    return "res://" + path.relative_to(ROOT).as_posix()


def adaptation(name, entry):
    source = entry["source"]
    if "EnvWaterFall" in name or name == "dummy_material_0" and "/Water/" in source and "Cascade" in source:
        return "waterfall", {"kind": "waterfall", "origin": "VANITAS court_waterfall shader"}
    if "EnvWaterSctoll" in name or name.startswith("EnvWtrMi_River") or name == "EnvWtrMM_River_Translucent":
        return "water", {"kind": "water", "origin": "VANITAS natural_stream shader; UV edge fade disabled, opacity 0.88, no refraction"}
    if name == "EnvMdrMM_Mansion_C_Window" or name == "EnvObjMi_Invention_Showcase_A_Glass":
        kind = "mirror" if "Mirror" in source else "glass"
        return kind, {"kind": kind, "origin": "Godot StandardMaterial3D PBR adaptation; no original cubemap"}
    if name == "dummy_material_0" and "/EnvLsc_Common/" in source and "Rock" in source:
        return "rock", {"kind": "rock", "origin": "VANITAS natural_map/rock material"}
    reference = references.get(source, {}).get(name)
    path = SOURCE / reference if reference else namespace["resolve"](materials, name)
    native = properties(path)
    params = native.get("TextureParameters", {})
    if params.get("GrdV1_Texture_cl") and params.get("GrdV2_Texture_cl"):
        return name, {"kind": "ground", "primary": texture(params["GrdV1_Texture_cl"]), "secondary": texture(params["GrdV2_Texture_cl"]), "origin": reference, "limitation": "New Godot world projection and authored blend; original layer weights are unavailable"}
    if name == "FxMii_EnvBranchBroke_A" and params.get("BaseTexture") and params.get("OpacityTexture"):
        return "branch_leaves", {"kind": "foliage", "albedo": texture(params["BaseTexture"]), "mask": texture(params["OpacityTexture"]), "origin": reference, "limitation": "Source albedo and opacity red channel; no debris motion or wind"}
    raise ValueError("No justified environment-material adaptation for this slot")


for entry in entries:
    if not entry["missing_materials"]:
        continue
    document = json.loads((SOURCE / entry["source"]).read_text())
    bindings, unresolved = [], []
    for missing in entry["missing_materials"]:
        name = missing["material"]
        try:
            key, specification = adaptation(name, entry)
            if key in specs and specs[key] != specification:
                raise ValueError("Conflicting material plan: " + key)
            specs[key] = specification
            count = 0
            for mesh in document["meshes"]:
                for index, primitive in enumerate(mesh["primitives"]):
                    material_index = primitive.get("material")
                    if material_index is not None and document["materials"][material_index]["name"] == name:
                        bindings.append({"mesh": mesh["name"], "surface": index, "expected_surfaces": len(mesh["primitives"]), "material": key, "source_material": name})
                        count += 1
            if not count:
                raise ValueError("Source material has no bound primitive")
        except (ValueError, KeyError, OSError) as error:
            unresolved.append({"material": name, "reason": str(error).replace(str(SOURCE) + "/", "")})
    if bindings:
        models.append({"source": entry["source"], "model": "res://assets/octopath/" + entry["file"], "bindings": bindings, "unresolved": unresolved})
    else:
        pending.append({"source": entry["source"], "unresolved": unresolved})

plan = {"status": "CHỜ NGƯỜI DÙNG DUYỆT", "materials": specs, "models": models, "pending": pending, "source_recovery_unchanged": True}
(OUTPUT / "plan.json").write_text(json.dumps(plan, ensure_ascii=False, indent=2) + "\n")
print("Adaptable models:", len(models), "fully covered:", sum(not model["unresolved"] for model in models), "remaining:", len(pending))
print("Material families:", dict(Counter(spec["kind"] for spec in specs.values())))
print("Plan:", OUTPUT / "plan.json")
