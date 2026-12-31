"""Extract supported source grading channels from an existing UAssetAPI JSON dump."""

import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def channels(node):
    if isinstance(node, list):
        for item in node:
            yield from channels(item)
    elif isinstance(node, dict):
        if "Times" in node and "Values" in node:
            yield node
        else:
            for item in node.values():
                yield from channels(item)


def unwrap(node):
    while isinstance(node, list) and len(node) == 1 and "Value" in node[0]:
        node = node[0]["Value"]
    return node


def prepare(source, output):
    document = json.loads(source.read_text())
    exports = document["Exports"]
    wanted = {"Settings.WhiteTemp", "Settings.BloomIntensity", "Settings.ColorSaturation", "Settings.ColorGammaShadows"}
    tracks = {}
    for export in exports:
        props = {p["Name"]: p.get("Value") for p in export.get("Data", [])}
        if "PropertyBinding" not in props:
            continue
        binding = {p["Name"]: p.get("Value") for p in props["PropertyBinding"]}
        path = binding.get("PropertyPath")
        if path not in wanted:
            continue
        if path in tracks:
            raise ValueError("Multiple tracks require section/blend evaluation: " + path)
        sections = props.get("Sections", [])
        if len(sections) != 1:
            raise ValueError("Expected one section: " + path)
        curves = []
        for channel in channels(exports[sections[0]["Value"] - 1].get("Data", [])):
            keys = []
            for time, value in zip(channel["Times"], channel["Values"], strict=True):
                tangent = value["Tangent"]
                if any(float(tangent.get(k, 0)) != 0 for k in ("ArriveTangent", "LeaveTangent")) or tangent["TangentWeightMode"] != "RCTWM_WeightedNone":
                    raise ValueError("Nonzero/weighted tangents need a different evaluator: " + path)
                if value["InterpMode"] not in {"RCIM_Cubic", "RCIM_Linear", "RCIM_Constant"}:
                    raise ValueError("Unsupported interpolation: " + path)
                keys.append({"t": time["Value"], "v": float(value["Value"]), "mode": value["InterpMode"]})
            if not keys:
                raise ValueError("No keyed values: " + path)
            curves.append(keys)
        tracks[path] = curves
    if set(tracks) != wanted or any(len(tracks[p]) != (4 if p.endswith(("ColorSaturation", "ColorGammaShadows")) else 1) for p in wanted):
        raise ValueError("Required channels missing or ambiguous")
    settings = {}
    for export in exports:
        if "PostProcessVolume" in export["ObjectName"]:
            for prop in export.get("Data", []):
                if prop["Name"] == "Settings":
                    settings = {p["Name"]: unwrap(p.get("Value")) for p in prop["Value"]}
    result = {"source": "Level/Sequencer/Common_Time/SeqSub_Color_City_A", "tracks": tracks,
              "bloom_threshold": float(settings["BloomThreshold"]),
              "vignette": float(settings["VignetteIntensity"]),
              "exposure_bias": float(settings["AutoExposureBias"]),
              "limits": "Single unweighted sections, zero-tangent cubic/linear/constant keys only. Phase-to-hour mapping and LDR adaptation are authored in Godot; not Unreal playback."}
    output.write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n")
    print("Extracted four grading tracks:", output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    output = args.output.resolve()
    if not output.is_relative_to(ROOT / "art_source/proposals") or output.exists():
        parser.error("Choose a new JSON file inside a proposal")
    prepare(args.source.resolve(strict=True), output)
