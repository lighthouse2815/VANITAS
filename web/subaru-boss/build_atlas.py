#!/usr/bin/env python3
"""Đóng gói toàn bộ sprite ronin 8 hướng thành 1 atlas PNG + JSON gọn nhẹ cho bản web."""
from __future__ import annotations

import json
import shutil
from pathlib import Path

from PIL import Image

REPO_ROOT = Path(__file__).resolve().parents[2]
SRC_RONIN = REPO_ROOT / "assets/characters/ronin/face_motion"
SRC_CHARS = REPO_ROOT / "assets/characters"
OUT_DIR = Path(__file__).resolve().parent / "assets"


def build() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    shutil.copy2(SRC_CHARS / "subaru.png", OUT_DIR / "subaru.png")
    shutil.copy2(SRC_CHARS / "invisible_providence.png", OUT_DIR / "invisible_providence.png")

    action_files = sorted(SRC_RONIN.glob("action-*.json"))
    frame_paths: list[str] = []
    frame_to_idx: dict[str, int] = {}
    clips: dict[str, dict] = {}
    origin_xy: tuple[float, float] | None = None

    for af in action_files:
        data = json.loads(af.read_text(encoding="utf-8"))
        if origin_xy is None:
            origin_xy = (float(data["output_origin"][0]), float(data["output_origin"][1]))
        indices: list[int] = []
        for rel in data["frames"]:
            if rel not in frame_to_idx:
                frame_to_idx[rel] = len(frame_paths)
                frame_paths.append(rel)
            indices.append(frame_to_idx[rel])
        clips[data["clip"]] = {
            "l": 1 if data.get("loop", False) else 0,
            "d": [int(ms) for ms in data["durations_ms"]],
            "f": indices,
        }

    assert origin_xy is not None
    ox0, oy0 = origin_xy

    # Crop sát vùng không trong suốt, deduplicate ảnh trùng byte
    items: list[dict] = []
    sig_to_slot: dict[bytes, int] = {}
    remap: list[int] = []
    for idx, rel in enumerate(frame_paths):
        im = Image.open(SRC_RONIN / rel).convert("RGBA")
        bbox = im.getbbox()
        if bbox is None:
            cropped = Image.new("RGBA", (1, 1), (0, 0, 0, 0))
            bx, by = int(round(ox0)), int(round(oy0))
        else:
            bx, by, bx2, by2 = bbox
            cropped = im.crop((bx, by, bx2, by2))
        w, h = cropped.size
        ox = round(bx - ox0, 2)
        oy = round(by - oy0, 2)
        sig = (w, h, ox, oy).__repr__().encode() + cropped.tobytes()
        if sig in sig_to_slot:
            remap.append(sig_to_slot[sig])
        else:
            slot = len(items)
            sig_to_slot[sig] = slot
            remap.append(slot)
            items.append({"slot": slot, "img": cropped, "w": w, "h": h, "ox": ox, "oy": oy})

    # Shelf-pack sắp xếp theo chiều cao giảm dần, padding 1px tránh bleeding
    pad = 1
    atlas_w = 2048
    order = sorted(range(len(items)), key=lambda i: (-items[i]["h"], -items[i]["w"]))
    cx, cy, row_h = pad, pad, 0
    placed: list[tuple[int, int, int]] = []
    for i in order:
        w, h = items[i]["w"], items[i]["h"]
        if cx + w + pad > atlas_w:
            cx = pad
            cy += row_h + pad
            row_h = 0
        placed.append((i, cx, cy))
        items[i]["x"] = cx
        items[i]["y"] = cy
        cx += w + pad
        if h > row_h:
            row_h = h
    atlas_h = cy + row_h + pad

    atlas = Image.new("RGBA", (atlas_w, atlas_h), (0, 0, 0, 0))
    for i, px, py in placed:
        atlas.paste(items[i]["img"], (px, py))

    # Gộp màu về RGBA tối ưu (lossless)
    atlas_path = OUT_DIR / "ronin_atlas.png"
    atlas.save(atlas_path, format="PNG", optimize=True, compress_level=9)

    # Cập nhật chỉ số frame sau khi dedup
    for clip in clips.values():
        clip["f"] = [remap[i] for i in clip["f"]]

    frames_meta = [
        [it["x"], it["y"], it["w"], it["h"], it["ox"], it["oy"]] for it in items
    ]
    meta_path = OUT_DIR / "ronin_atlas.json"
    meta_path.write_text(
        json.dumps({"w": atlas_w, "h": atlas_h, "frames": frames_meta, "clips": clips}, separators=(",", ":")),
        encoding="utf-8",
    )
    print(f"Atlas: {atlas_w}x{atlas_h}, unique frames={len(items)}/{len(frame_paths)}, clips={len(clips)}")
    print(f"  ronin_atlas.png: {atlas_path.stat().st_size / 1024:.1f} KB")
    print(f"  ronin_atlas.json: {meta_path.stat().st_size / 1024:.1f} KB")
    print(f"  subaru.png: {(OUT_DIR / 'subaru.png').stat().st_size / 1024:.1f} KB")
    print(f"  invisible_providence.png: {(OUT_DIR / 'invisible_providence.png').stat().st_size / 1024:.1f} KB")


if __name__ == "__main__":
    build()
