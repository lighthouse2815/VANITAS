"""Extract supported timing/lifetime/color from the locally supplied particle JSON."""
import ast
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
particle = json.loads(Path(sys.argv[1]).read_text())
output = Path(sys.argv[2]).resolve()
source_rotation = sys.argv[3:] == ["--source-rotation"]
source_layout = sys.argv[3:] == ["--source-layout"] or source_rotation
if sys.argv[3:] and not source_layout:
    raise ValueError("Use --source-layout or --source-rotation")
if output.exists() or not output.is_relative_to(ROOT / "art_source/proposals"):
    raise ValueError("Choose a new proposal directory")
parser = ROOT / "tools/prepare_octopath_lightning.py"
definitions = ast.Module(body=[n for n in ast.parse(parser.read_text()).body if isinstance(n, ast.FunctionDef) and n.name in {"value", "properties", "reference"}], type_ignores=[])
namespace = {"particle": particle}
exec(compile(definitions, str(parser), "exec"), namespace)
properties, reference = namespace["properties"], namespace["reference"]
exports = particle["Exports"]
source = ROOT / "assets/octopath/material_adaptations/fx_lightning/manifest.json"
manifest = json.loads(source.read_text())
systems = [e for e in exports if e["ClassIndex"] < 0 and particle["Imports"][-e["ClassIndex"] - 1]["ObjectName"] == "ParticleSystem"]
if len(systems) != 1 or systems[0]["ObjectName"] != Path(manifest["source_particle"]).stem:
    raise ValueError("Unexpected source particle system")


def table(raw, width):
    t = raw["Table"]
    if t["Op"] != 1 or t["EntryStride"] != width:
        raise ValueError("Unsupported distribution table")
    values = [float(v) for v in t["Values"].values()]
    if len(values) != t["EntryCount"] * width:
        raise ValueError("Unexpected table length")
    return {"values": [values[i:i + width] for i in range(0, len(values), width)], "scale": float(t.get("TimeScale", 0)), "bias": float(t.get("TimeBias", 0))}


def sample(t, age):
    x = max(0, min(len(t["values"]) - 1, (age - t["bias"]) * t["scale"]))
    a = int(x)
    b = min(a + 1, len(t["values"]) - 1)
    return [v + (w - v) * (x - a) for v, w in zip(t["values"][a], t["values"][b])]


def vector_distribution(raw):
    t = raw["Table"]
    if t["Op"] == 1:
        return {"kind": "curve", **table(raw, 3)}
    if t["Op"] == 2 and t["EntryCount"] == 1 and t["EntryStride"] == 6 and t["SubEntryStride"] == 3:
        values = [float(v) for v in t["Values"].values()]
        if len(values) == 6:
            return {"kind": "uniform", "from": values[:3], "to": values[3:]}
    raise ValueError("Vector distribution requires separate conversion")


emitters = []
for link in manifest["source_links"]:
    lod = properties(exports[link["lod_export"] - 1])
    required = properties(exports[lod["RequiredModule"] - 1])
    typed = properties(exports[lod["TypeDataModule"] - 1])
    if not lod.get("bEnabled", True) or not typed.get("bOverrideMaterial", False) or reference(typed["Mesh"]) + ".gltf" != link["mesh"] or reference(required["Material"]) + ".mat" != link["material"]:
        raise ValueError("Source LOD no longer matches the verified mesh/material link")
    modules = {}
    for index in lod["Modules"].values():
        export = exports[index - 1]
        kind = particle["Imports"][-export["ClassIndex"] - 1]["ObjectName"]
        if kind in modules:
            raise ValueError("Duplicate module needs explicit ordering")
        modules[kind] = properties(export)
    lifetime = modules["ParticleModuleLifetime"]["Lifetime"]
    if lifetime["Table"]["Op"] != 2:
        raise ValueError("Expected uniform lifetime")
    spawn = properties(exports[lod["SpawnModule"] - 1])
    rate = table(spawn["Rate"], 1)
    rate_scale = table(spawn["RateScale"], 1)
    if len(rate["values"]) != 1 or len(rate_scale["values"]) != 1 or required["EmitterLoops"] != 1:
        raise ValueError("Only constant-rate, single-loop emitters supported")
    burst_scale = sample(table(spawn["BurstScale"], 1), 0)[0]
    if burst_scale != 1:
        raise ValueError("Burst scale requires separate conversion")
    bursts = list(spawn["BurstList"].values())
    if any(b["CountLow"] != -1 for b in bursts):
        raise ValueError("Random burst count unsupported")
    color = table(modules["ParticleModuleColorOverLife"]["ColorOverLife"], 3)
    alpha = table(modules["ParticleModuleColorOverLife"]["AlphaOverLife"], 1)
    knots = {0.0, 1.0}
    for t in [color, alpha]:
        if t["scale"] > 0:
            knots.update(t["bias"] + i / t["scale"] for i in range(len(t["values"])) if 0 < t["bias"] + i / t["scale"] < 1)
    ramp = [{"time": t, "color": sample(color, t) + sample(alpha, t)} for t in sorted(knots)]
    emitters.append({"name": link["emitter"], "scene": "res://assets/octopath/material_adaptations/fx_lightning/models/" + str(Path(link["mesh"]).with_suffix(".tscn")), "delay": float(required.get("EmitterDelay", 0)), "duration": float(required["EmitterDuration"]), "lifetime_min": float(lifetime["MinValue"]), "lifetime_max": float(lifetime["MaxValue"]), "bursts": [{"time": float(b["Time"]), "count": b["Count"]} for b in bursts], "rate": rate["values"][0][0] * rate_scale["values"][0][0], "ramp": ramp, "lod_export": link["lod_export"], "unconverted_modules": sorted(k for k in modules if k not in ["ParticleModuleLifetime", "ParticleModuleColorOverLife"])})
    if source_layout:
        spec = emitters[-1]
        if not required.get("bUseLocalSpace", False):
            raise ValueError("World-space emitter needs separate conversion")
        spec["initial_size"] = vector_distribution(modules["ParticleModuleSize"]["StartSize"])
        if spec["initial_size"]["kind"] == "curve" and len(spec["initial_size"]["values"]) != 1:
            raise ValueError("Changing initial size needs emitter-time sampling")
        growth = modules.get("ParticleModuleSizeMultiplyLife")
        spec["size_over_life"] = vector_distribution(growth["LifeMultiplier"]) if growth else {"kind": "curve", "values": [[1, 1, 1]], "scale": 0, "bias": 0}
        converted = {"ParticleModuleSize", "ParticleModuleSizeMultiplyLife"}
        if source_rotation:
            for module, field, target in [("ParticleModuleMeshRotation", "StartRotation", "initial_rotation"), ("ParticleModuleMeshRotationRate", "StartRotationRate", "rotation_rate")]:
                if module in modules:
                    distribution = vector_distribution(modules[module][field])
                    if distribution["kind"] == "curve" and len(distribution["values"]) != 1:
                        raise ValueError("Rotation must be constant or uniform")
                    if target == "rotation_rate":
                        vectors = distribution["values"] if distribution["kind"] == "curve" else [distribution["from"], distribution["to"]]
                        if any(v[0] != 0 or v[1] != 0 for v in vectors):
                            raise ValueError("Only source Z/yaw rotation rate is supported")
                    spec[target] = distribution
                    converted.add(module)
        if "ParticleModuleLocation" in modules and "ParticleModuleLocationEmitterDirect" not in modules:
            location = vector_distribution(modules["ParticleModuleLocation"]["StartLocation"])
            if location["kind"] == "curve" and len(location["values"]) != 1:
                raise ValueError("Changing initial location needs emitter-time sampling")
            spec["local_location"] = location
            converted.add("ParticleModuleLocation")
        if source_rotation and "ParticleModuleLocationPrimitiveCylinder" in modules:
            cylinder = modules["ParticleModuleLocationPrimitiveCylinder"]
            radius = table(cylinder["StartRadius"], 1)
            height = table(cylinder["StartHeight"], 1)
            center = vector_distribution(cylinder["StartLocation"])
            if len(radius["values"]) != 1 or len(height["values"]) != 1 or center["kind"] != "curve" or len(center["values"]) != 1:
                raise ValueError("Cylinder needs constant radius, height and center")
            spec["cylinder"] = {"radius_cm": radius["values"][0][0], "height_cm": height["values"][0][0], "center_cm": center["values"][0], "godot_distribution": "uniform_disk", "source_defaults_unresolved": True}
        spec["unconverted_modules"] = [k for k in spec["unconverted_modules"] if k not in converted]
output.mkdir(parents=True)
(output / "recipe.json").write_text(json.dumps({"source": manifest["source_particle"], "emitters": emitters, "presentation_size_metres": 3.2, "source_transform_not_converted": True, "source_layout": source_layout, "source_rotation": source_rotation, "sample_seed": 20261231, "uniform_size_sampled_at_build": source_layout}, ensure_ascii=False, indent=2) + "\n")
print("Playback recipe:", len(emitters), "emitters")
