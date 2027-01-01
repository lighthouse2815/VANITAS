"""Translate supplied Cascade emitter data to Godot particle parameters."""


from prepare_octopath_map import ROOT, plain


def props(export):
    return {p["Name"]: plain(p) for p in export.get("Data", [])}


def sequence(value):
    return list(value.values()) if isinstance(value, dict) else value or []


def vector(value):
    while isinstance(value, dict) and "X" not in value and len(value) == 1:
        value = next(iter(value.values()))
    return [float(value.get(k, 0)) for k in ("X", "Y", "Z")]


def distribution(raw, width=1, default=0.0):
    table = raw.get("Table", {})
    values = [float(v) for v in sequence(table.get("Values", []))]
    if values:
        return [values[i:i + width] for i in range(0, len(values), width) if len(values[i:i + width]) == width]
    return [[default] * width]


def bounds(raw, width=1, default=0.0):
    rows = distribution(raw, width, default)
    return [[min(row[i] for row in rows) for i in range(width)], [max(row[i] for row in rows) for i in range(width)]]


def reference(document, index):
    entry = document["Imports"][-index - 1]
    while entry["OuterIndex"] < 0:
        entry = document["Imports"][-entry["OuterIndex"] - 1]
    return entry["ObjectName"]


def convert(components, get_document, native_material, texture):
    systems = {}
    result = []
    for component in components:
        source = component["properties"]["Template"]
        if source not in systems:
            document = get_document(source)
            exports, imports = document["Exports"], document["Imports"]
            system = next(e for e in exports if e["ClassIndex"] < 0 and imports[-e["ClassIndex"] - 1]["ObjectName"] == "ParticleSystem")
            converted = []
            for emitter_index in sequence(props(system).get("Emitters")):
                emitter = props(exports[emitter_index - 1])
                levels = sequence(emitter.get("LODLevels"))
                if not levels:
                    continue
                lod = props(exports[levels[0] - 1])
                if lod.get("bEnabled") is False:
                    continue
                required = props(exports[lod["RequiredModule"] - 1])
                modules = {}
                for index in sequence(lod.get("Modules")):
                    entry = exports[index - 1]
                    kind = imports[-entry["ClassIndex"] - 1]["ObjectName"]
                    modules[kind] = props(entry)
                spawn = props(exports[lod["SpawnModule"] - 1]) if lod.get("SpawnModule", 0) > 0 else {}
                life = bounds(modules.get("ParticleModuleLifetime", {}).get("Lifetime", {}), default=1.0)
                rate = bounds(spawn.get("Rate", {}))[1][0] * bounds(spawn.get("RateScale", {}), default=1.0)[1][0]
                bursts = sequence(spawn.get("BurstList"))
                burst_count = sum(int(b.get("Count", 0)) for b in bursts)
                material_source = reference(document, int(required["Material"]))
                material = native_material(material_source)
                parameters = material.get("TextureParameters", {})
                color_ref = next((parameters[k] for k in ("ColorMap", "BaseTex", "Texture", "MainTex", "ParticleTexture", "DiffuseTexture", "DecalColor", "Base_Texture", "NearTexture_Alpha", "FarTexture_Alpha") if parameters.get(k)), None)
                if color_ref is None:
                    color_ref = next((v for k, v in parameters.items() if any(s in k.lower() for s in ("color", "base", "diffuse", "main")) and "normal" not in k.lower()), None)
                bird = material_source in {"/Game/Effect/MaterialEnv/FxMi_Env_Bird_A", "/Game/Effect/MaterialEnv/FxMi_Env_Bird_B"}
                if color_ref is None and not bird:
                    raise ValueError("Particle color texture unresolved: " + material_source + " " + str(list(parameters)))
                spec = {"name": str(emitter.get("EmitterName", "Emitter")), "texture": texture(color_ref) if color_ref else "",
                        "bird": bird,
                        "alpha_from_red": "NearTexture_Alpha" in parameters,
                        "source_material": material_source, "lifetime": [max(0.05, life[0][0]), max(0.05, life[1][0])],
                        "rate": rate, "burst": burst_count, "local": bool(required.get("bUseLocalSpace", False)),
                        "atlas": [int(required.get("SubImages_Horizontal", 1)), int(required.get("SubImages_Vertical", 1))],
                        "additive": "Additive" in str(material.get("BlendMode", "")),
                        "size": bounds(modules.get("ParticleModuleSize", {}).get("StartSize", {}), 3, 1.0),
                        "velocity": bounds(modules.get("ParticleModuleVelocity", {}).get("StartVelocity", {}), 3),
                        "gravity": bounds(modules.get("ParticleModuleAcceleration", {}).get("Acceleration", {}), 3),
                        "location": bounds(modules.get("ParticleModuleLocation", {}).get("StartLocation", {}), 3),
                        "source_modules": sorted(modules)}
                typed = props(exports[lod["TypeDataModule"] - 1]) if lod.get("TypeDataModule", 0) > 0 else {}
                if typed.get("Mesh", 0) < 0:
                    path = reference(document, typed["Mesh"]).removeprefix("/Game/") + ".gltf"
                    candidates = [ROOT / "assets/octopath" / path, ROOT / "assets/octopath/recovered_models" / path]
                    mesh = next((p for p in candidates if p.is_file()), None)
                    if mesh is None:
                        raise ValueError("Missing provided particle mesh: " + path)
                    spec["mesh"] = "res://" + mesh.relative_to(ROOT).as_posix()
                cylinder = modules.get("ParticleModuleLocationPrimitiveCylinder")
                if cylinder:
                    spec["cylinder"] = {"radius": bounds(cylinder.get("StartRadius", {}))[1][0] * 0.01,
                                        "height": bounds(cylinder.get("StartHeight", {}))[1][0] * 0.01,
                                        "center": distribution(cylinder.get("StartLocation", {}), 3)[0]}
                color = modules.get("ParticleModuleColorOverLife", {})
                spec["color"] = distribution(color.get("ColorOverLife", {}), 3, 1.0)
                spec["alpha"] = distribution(color.get("AlphaOverLife", {}), 1, 1.0)
                spec["scale"] = distribution(modules.get("ParticleModuleSizeMultiplyLife", {}).get("LifeMultiplier", {}), 3, 1.0)
                rotation = modules.get("ParticleModuleRotationRate", {}).get("StartRotationRate", {})
                spec["rotation_rate"] = [v[0] * 360 for v in bounds(rotation)]
                if not rate and not burst_count:
                    continue
                converted.append(spec)
            systems[source] = converted
        result.append({"node": component["node"], "source": source, "emitters": systems[source],
                       "weather": "poison" if "Poison" in source else "rain" if "Rain" in source else "always"})
    return result
