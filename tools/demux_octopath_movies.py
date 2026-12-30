"""Demux supplied plaintext USM videos with WannaCRI 0.3.3, without keys.

python tools/demux_octopath_movies.py SOURCE_DIRECTORY OUTPUT_DIRECTORY
Run with a tool environment containing WannaCRI; not a Godot dependency.
"""

import json
from pathlib import Path
import sys

from wannacri.usm import Usm

source_root = Path(sys.argv[1]).resolve()
output_root = Path(sys.argv[2]).resolve()
output_root.mkdir(parents=True, exist_ok=True)
manifest = []
for source in sorted(source_root.glob("*.usm")):
    movie = Usm.open(str(source), encoding="shift-jis", key=None)
    if len(movie.videos) != 1 or movie.audios or movie.alphas:
        raise ValueError(f"Unsupported multistream background: {source.name}")
    header = movie.videos[0].header_page
    outputs = movie.demux(str(output_root), save_pages=False, folder_name=source.name)
    video = Path(outputs[0][0])
    manifest.append({
        "source": source.name,
        "video": video.relative_to(output_root).as_posix(),
        "framerate_n": header.get("framerate_n").val,
        "framerate_d": header.get("framerate_d").val,
        "total_frames": header.get("total_frames").val,
    })
(output_root / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")
print(f"Demuxed {len(manifest)} original video streams without keys")
