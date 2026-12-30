"""Convert user-provided USM backgrounds with FFmpeg into Godot Theora videos.

python3 tools/import_octopath_movies.py MOVIE_DIRECTORY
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
def convert(source):
    target = OUTPUT / (source.stem + ".ogv")
    temporary = target.with_suffix(".ogv.tmp")
    bitrate = "3500k" if "1080p" in source.stem else "2000k"
    result = subprocess.run(["ffmpeg", "-nostdin", "-hide_banner", "-loglevel", "error", "-xerror", "-i", str(source), "-map", "0:v:0", "-map", "0:a?", "-c:v", "libtheora", "-b:v", bitrate, "-speed_level", "2", "-c:a", "libvorbis", "-q:a", "4", "-f", "ogg", "-y", str(temporary)], stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
    entry = {"source": source.name, "file": target.name, "video_bitrate": bitrate}
    if result.returncode == 0 and temporary.is_file() and temporary.stat().st_size:
        temporary.replace(target)
        print("Converted", target.name, flush=True)
    else:
        entry["error"] = result.stderr.decode(errors="replace")[:500]
        if temporary.exists():
            temporary.unlink()
    return entry


with ThreadPoolExecutor(max_workers=2) as pool:
    report = list(pool.map(convert, sorted(SOURCE.glob("*.usm"))))
(OUTPUT / "conversion-report.json").write_text(json.dumps(report, indent=2) + "\n")
sys.exit(1 if any("error" in entry for entry in report) else 0)
