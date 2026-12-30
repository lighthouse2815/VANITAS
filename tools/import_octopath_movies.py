"""Convert original demuxed backgrounds with FFmpeg into Godot Theora videos.

python3 tools/import_octopath_movies.py DEMUXED_DIRECTORY
No encryption keys or reconstruction of missing frames are used.
"""

import json
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import subprocess
import sys

SOURCE = Path(sys.argv[1]).resolve()
OUTPUT = Path(__file__).resolve().parents[1] / "assets/octopath/movies"
OUTPUT.mkdir(parents=True, exist_ok=True)
def convert(movie):
    source = SOURCE / movie["video"]
    target = OUTPUT / (Path(movie["source"]).stem + ".ogv")
    temporary = target.with_suffix(".ogv.tmp")
    bitrate = "3500k" if "1080p" in movie["source"] else "2000k"
    fps = str(movie["framerate_n"]) + "/" + str(movie["framerate_d"])
    result = subprocess.run(["ffmpeg", "-nostdin", "-hide_banner", "-loglevel", "error", "-xerror", "-r", fps, "-i", str(source), "-map", "0:v:0", "-c:v", "libtheora", "-b:v", bitrate, "-speed_level", "2", "-f", "ogg", "-y", str(temporary)], stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
    entry = {"source": movie["source"], "file": target.name, "video_bitrate": bitrate, "frames": movie["total_frames"], "fps": fps}
    if result.returncode == 0 and temporary.is_file() and temporary.stat().st_size:
        temporary.replace(target)
        print("Converted", target.name, flush=True)
    else:
        entry["error"] = result.stderr.decode(errors="replace")[:500]
        if temporary.exists():
            temporary.unlink()
    return entry


with ThreadPoolExecutor(max_workers=2) as pool:
    report = list(pool.map(convert, json.loads((SOURCE / "manifest.json").read_text())))
(OUTPUT / "conversion-report.json").write_text(json.dumps(report, indent=2) + "\n")
sys.exit(1 if any("error" in entry for entry in report) else 0)
