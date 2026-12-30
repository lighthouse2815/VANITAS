"""Convert unencrypted, user-provided AWB banks into Godot Ogg Vorbis files.

python3 tools/import_octopath_audio.py CRIWARE_DIRECTORY VGMSTREAM_CLI [REPORT_FILENAME] [WORKERS]
Requires existing FFmpeg. No keys or encrypted streams are accepted.
"""

from concurrent.futures import ThreadPoolExecutor, as_completed
import json
from pathlib import Path
import subprocess
import sys

SOURCE = Path(sys.argv[1]).resolve()
DECODER = str(Path(sys.argv[2]).resolve())
OUTPUT = Path(__file__).resolve().parents[1] / "assets/octopath/audio"
OUTPUT.mkdir(parents=True, exist_ok=True)
REPORT = OUTPUT / (sys.argv[3] if len(sys.argv) > 3 else "conversion-report.json")
WORKERS = int(sys.argv[4]) if len(sys.argv) > 4 else 4
jobs = []
blocked = []

# AFS2's public container table is documented by vgmstream/src/meta/awb.c.
# Inspect the declared HCA cipher type before invoking any decoder.
for bank in sorted(SOURCE.glob("*.awb")):
    with bank.open("rb") as stream:
        header = stream.read(16)
        if header[:4] != b"AFS2":
            blocked.append({"bank": bank.name, "reason": "Unsupported container"})
            continue
        offset_size = header[5]
        id_size = int.from_bytes(header[6:8], "little")
        count = int.from_bytes(header[8:12], "little")
        alignment = int.from_bytes(header[12:14], "little")
        if offset_size not in {2, 4} or id_size not in {2, 4} or not alignment:
            blocked.append({"bank": bank.name, "reason": "Unsupported table format"})
            continue
        ids = stream.read(count * id_size)
        offsets = stream.read((count + 1) * offset_size)
        for index in range(count):
            offset = int.from_bytes(offsets[index * offset_size:(index + 1) * offset_size], "little")
            offset = (offset + alignment - 1) // alignment * alignment
            stream.seek(offset)
            hca = stream.read(8)
            if hca[:4] != b"HCA\0":
                blocked.append({"bank": bank.name, "stream": index + 1, "reason": "Unsupported codec/header"})
                continue
            size = int.from_bytes(hca[6:8], "big")
            if not 8 <= size <= 4096:
                blocked.append({"bank": bank.name, "stream": index + 1, "reason": "Invalid HCA header"})
                continue
            hca += stream.read(size - 8)
            cipher = hca.find(b"ciph")
            if cipher < 0 or cipher + 6 > len(hca) or hca[cipher + 4:cipher + 6] != b"\0\0":
                blocked.append({"bank": bank.name, "stream": index + 1, "reason": "Encrypted or unknown cipher; not decoded"})
                continue
            wave_id = int.from_bytes(ids[index * id_size:(index + 1) * id_size], "little")
            target = OUTPUT / bank.stem / f"stream_{index+1:05d}_id_{wave_id:05d}.ogg"
            target.parent.mkdir(parents=True, exist_ok=True)
            jobs.append((bank, index + 1, wave_id, target))


def convert(job):
    bank, index, wave_id, target = job
    result = {"bank": bank.name, "stream": index, "wave_id": wave_id, "file": target.relative_to(OUTPUT).as_posix()}
    if target.is_file():
        return result
    temporary = target.with_suffix(".ogg.tmp")
    decoder = subprocess.Popen([DECODER, "-i", "-p", "-s", str(index), str(bank)], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    try:
        encoder = subprocess.run(["ffmpeg", "-nostdin", "-hide_banner", "-loglevel", "error", "-f", "wav", "-i", "pipe:0", "-c:a", "libvorbis", "-q:a", "4", "-f", "ogg", "-y", str(temporary)], stdin=decoder.stdout, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
        decoder.stdout.close()
        decoded = decoder.wait()
        if decoded or encoder.returncode or not temporary.is_file() or temporary.stat().st_size == 0:
            result["error"] = f"Decoder={decoded}; encoder={encoder.returncode}; {encoder.stderr.decode(errors='replace')[:300]}"
            if temporary.exists():
                temporary.unlink()
        else:
            temporary.replace(target)
    finally:
        if decoder.poll() is None:
            decoder.terminate()
            decoder.wait()
    return result


report = {"banks": len(list(SOURCE.glob("*.awb"))), "streams": [], "blocked": blocked}
with ThreadPoolExecutor(max_workers=WORKERS) as pool:
    futures = [pool.submit(convert, job) for job in jobs]
    for i, future in enumerate(as_completed(futures), 1):
        report["streams"].append(future.result())
        if i % 500 == 0:
            print(f"Converted {i}/{len(jobs)} streams", flush=True)
            REPORT.write_text(json.dumps(report, indent=2) + "\n")
report["streams"].sort(key=lambda item: (item["bank"], item["stream"]))
REPORT.write_text(json.dumps(report, indent=2) + "\n")
failures = sum("error" in item for item in report["streams"])
print(f"Finished: {len(jobs)} streams, {failures} errors, {len(blocked)} blocked", flush=True)
sys.exit(1 if failures else 0)
