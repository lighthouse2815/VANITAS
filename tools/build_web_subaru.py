#!/usr/bin/env python3
"""Đóng gói và xuất riêng cảnh Đền Tro (boss Subaru) từ Godot 4.7.2 cho Cloudflare Pages."""
from __future__ import annotations

import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "build" / "web-subaru"
PRESETS_PATH = ROOT / "export_presets.cfg"
CHUNK_BYTES = 19 * 1024 * 1024  # 19 MiB (dưới trần 25 MiB/file của Cloudflare Pages)

# Scene khác không đóng gói vào bản test Đền Tro
DYNAMIC_SKIP_FILES = {
    "res://scenes/octopath_city.tscn",
    "res://scenes/city.tscn",
    "res://scenes/silverwood.tscn",
    "res://assets/data/octopath_city.json",
    "res://assets/characters/ash_wraith_combat.png",
    "res://assets/characters/ash_wraith.png",
    "res://assets/characters/ash_wraith_frames.tres",
}


def collect_dependencies() -> list[str]:
    seeds = [
        "res://scenes/main.tscn",
        "res://scripts/world_clock.gd",
        "res://scripts/game_menu.gd",
        "res://scripts/subaru_authority.gd",
        "res://scripts/temple_stage.gd",
        "res://scripts/field_fx.gd",
        "res://scripts/sword_feedback.gd",
        "res://scripts/brazier_light.gd",
        "res://assets/characters/ronin/face_motion/ronin.tres",
        "res://assets/characters/subaru_portrait.png",
        "res://assets/characters/subaru_magic.png",
        "res://assets/characters/subaru_power.png",
        "res://assets/characters/subaru_spell.png",
        "res://assets/characters/invisible_providence.png",
        "res://assets/shaders/flame.gdshader",
        "res://assets/shaders/temple_impact.gdshader",
        "res://assets/shaders/temple_rifts.gdshader",
    ]
    for ogg in sorted((ROOT / "assets/audio/subaru").glob("*.ogg")):
        seeds.append("res://" + ogg.relative_to(ROOT).as_posix())

    seen: set[str] = set()
    queue = list(seeds)
    while queue:
        rp = queue.pop()
        if rp in seen or rp in DYNAMIC_SKIP_FILES:
            continue
        p = ROOT / rp.removeprefix("res://")
        if not p.is_file():
            continue
        seen.add(rp)

        if p.suffix in {".tscn", ".tres", ".gd", ".gdshader"}:
            txt = p.read_text(errors="ignore")
            for ref in re.findall(r"res://[A-Za-z0-9_./\-]+", txt):
                if ref in DYNAMIC_SKIP_FILES:
                    continue
                target = ROOT / ref.removeprefix("res://")
                if target.is_file():
                    queue.append(ref)
        elif p.suffix == ".gltf":
            try:
                g = json.loads(p.read_text(errors="ignore"))
                for col in (g.get("buffers", []), g.get("images", [])):
                    for item in col:
                        uri = item.get("uri", "")
                        if uri and not uri.startswith("data:"):
                            child = (p.parent / uri).resolve()
                            if child.is_file():
                                queue.append("res://" + child.relative_to(ROOT.resolve()).as_posix())
            except Exception as exc:
                print(f"Cảnh báo đọc GLTF {rp}: {exc}", file=sys.stderr)

    # Bảo đảm không thiếu file con nếu companion.gd bị comment hoặc có preload ở city_resident.gd
    return sorted(seen)


def write_export_presets(files: list[str]) -> None:
    packed = ", ".join(json.dumps(f) for f in files)
    cfg = f"""[preset.0]

name="Web Subaru"
platform="Web"
runnable=true
dedicated_server=false
custom_features=""
export_filter="resources"
export_files=PackedStringArray({packed})
include_filter=""
exclude_filter=""
export_path="build/web-subaru/index.html"
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.0.options]

custom_template/debug=""
custom_template/release=""
variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=false
html/export_icon=false
html/custom_html_shell=""
html/head_include=""
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
html/experimental_virtual_keyboard=false
progressive_web_app/enabled=false
"""
    PRESETS_PATH.write_text(cfg, encoding="utf-8")


def split_large_file(path: Path) -> tuple[list[str], int] | None:
    size = path.stat().st_size
    if size <= CHUNK_BYTES:
        return None
    parts: list[str] = []
    with path.open("rb") as src:
        idx = 0
        while True:
            chunk = src.read(CHUNK_BYTES)
            if not chunk:
                break
            part_name = f"{path.name}.part{idx}"
            (path.parent / part_name).write_bytes(chunk)
            parts.append(part_name)
            idx += 1
    path.unlink()
    return parts, size


def sha8(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()[:8]


def build_html(
    manifest: dict[str, dict],
    file_sizes: dict[str, int],
    version: str,
) -> str:
    main_pack_url = f"index.pck?v={version}"
    if "index.pck" in file_sizes:
        file_sizes[main_pack_url] = file_sizes["index.pck"]
    godot_config = {
        "args": [],
        "canvasResizePolicy": 2,
        "ensureCrossOriginIsolationHeaders": False,
        "executable": "index",
        "experimentalVK": False,
        "fileSizes": file_sizes,
        "focusCanvas": True,
        "gdextensionLibs": [],
        "mainPack": main_pack_url,
    }
    return f"""<!doctype html>
<html lang="vi">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1, user-scalable=no" />
  <title>VANITAS — Đền Tro · Boss Subaru (Godot Web)</title>
  <style>
    * {{ box-sizing: border-box; }}
    html, body, #canvas {{
      margin: 0;
      padding: 0;
      border: 0;
      width: 100%;
      height: 100%;
      overflow: hidden;
      background: #07080d;
      color: #f0e6d2;
      font-family: ui-sans-serif, system-ui, -apple-system, "Segoe UI", sans-serif;
      touch-action: none;
    }}
    #canvas {{ display: block; }}
    #canvas:focus {{ outline: none; }}
    #toolbar {{
      position: fixed;
      top: 10px;
      right: 12px;
      z-index: 20;
      display: flex;
      gap: 6px;
      opacity: 0.78;
      transition: opacity 150ms ease;
    }}
    #toolbar:hover {{ opacity: 1; }}
    .tb-btn {{
      font: 600 11px/1 ui-sans-serif, system-ui, sans-serif;
      color: #efe5d0;
      background: rgba(12, 14, 22, 0.78);
      border: 1px solid rgba(243, 201, 123, 0.34);
      border-radius: 7px;
      padding: 6px 10px;
      cursor: pointer;
    }}
    .tb-btn:hover {{ border-color: rgba(243, 201, 123, 0.72); }}
    #status {{
      position: fixed;
      inset: 0;
      z-index: 30;
      display: flex;
      flex-direction: column;
      justify-content: center;
      align-items: center;
      gap: 12px;
      background: radial-gradient(circle at 50% 42%, #1f1730 0%, #090b12 68%);
      padding: 24px;
      text-align: center;
    }}
    #status h1 {{
      margin: 0;
      font-family: Georgia, "Times New Roman", serif;
      font-size: clamp(28px, 5vw, 44px);
      letter-spacing: 0.08em;
      color: #f6ebd6;
    }}
    #status p {{
      margin: 0;
      font-size: 13px;
      color: #b4a99a;
    }}
    #bar {{
      width: min(380px, 84vw);
      height: 8px;
      border-radius: 999px;
      background: rgba(255, 255, 255, 0.1);
      overflow: hidden;
      border: 1px solid rgba(243, 201, 123, 0.25);
    }}
    #bar-fill {{
      height: 100%;
      width: 0%;
      background: linear-gradient(90deg, #9b62f5, #f3c97b);
      transition: width 120ms ease;
    }}
    #status-notice {{
      display: none;
      max-width: 520px;
      padding: 12px 16px;
      border-radius: 10px;
      background: #4e2330;
      border: 1px solid #b5546a;
      color: #ffe8ec;
      font-size: 13px;
      white-space: pre-wrap;
    }}
    .tip {{
      font-size: 11px;
      color: rgba(220, 206, 184, 0.65);
      max-width: 520px;
      line-height: 1.5;
    }}
  </style>
</head>
<body>
  <canvas id="canvas">Trình duyệt của bạn không hỗ trợ WebGL2 / Canvas.</canvas>
  <div id="toolbar">
    <span class="tb-btn" style="cursor:default;opacity:.85">v{version} · Space lăn</span>
    <button type="button" class="tb-btn" id="btn-full" title="Toàn màn hình">Toàn MH</button>
  </div>
  <div id="status">
    <h1>VANITAS · Đền Tro</h1>
    <p id="status-text">Đang tải engine Godot Web...</p>
    <div id="bar"><div id="bar-fill"></div></div>
    <p class="tip">
      Bản Godot gốc 100% · Dame chém lên Subaru ngẫu nhiên <b>50–100</b> máu.<br />
      Trên web: <b>Space</b> để lăn né (tránh <b>Ctrl+W</b> đóng tab) · <b>V</b> để nhảy · Đã tối ưu FPS WebGL2.
    </p>
    <div id="status-notice"></div>
  </div>
  <script>
  // Khóa DPR = 1 trên web để tránh màn HiDPI nhân 2x–4x số pixel WebGL2.
  try {{ Object.defineProperty(window, "devicePixelRatio", {{ get: () => 1 }}); }} catch (_) {{}}
  (function () {{
    const CHUNKS = {json.dumps(manifest)};
    const VERSION = {json.dumps(version)};
    const statusText = document.getElementById("status-text");
    const barFill = document.getElementById("bar-fill");
    const btnFull = document.getElementById("btn-full");

    // Chặn phím tắt trình duyệt khi giữ Ctrl kết hợp phím game (chừa Ctrl+Shift+I DevTools).
    const CTRL_BLOCK = new Set([
      "KeyW", "KeyA", "KeyS", "KeyD", "KeyR", "KeyQ", "KeyE",
      "KeyF", "KeyP", "KeyN", "KeyT", "KeyJ", "KeyK", "Space",
    ]);
    window.addEventListener("keydown", (e) => {{
      if (e.code === "ControlLeft" || e.code === "ControlRight" || e.code === "Space" ||
          e.code.startsWith("Arrow") || ((e.ctrlKey || e.metaKey) && CTRL_BLOCK.has(e.code))) {{
        e.preventDefault();
      }}
    }}, {{ capture: true, passive: false }});
    window.addEventListener("wheel", (e) => {{
      if (e.ctrlKey || e.metaKey) e.preventDefault();
    }}, {{ passive: false }});
    window.addEventListener("contextmenu", (e) => e.preventDefault());

    btnFull.addEventListener("click", () => {{
      if (document.fullscreenElement) {{
        document.exitFullscreen?.().catch(() => {{}});
      }} else {{
        document.documentElement.requestFullscreen?.().catch(() => {{}});
      }}
    }});
    document.addEventListener("fullscreenchange", () => {{
      const full = Boolean(document.fullscreenElement);
      btnFull.textContent = full ? "Thoát MH" : "Toàn MH";
      if (!full) {{
        navigator.keyboard?.unlock?.();
      }} else {{
        navigator.keyboard?.lock?.([
          "KeyW", "KeyA", "KeyS", "KeyD", "KeyQ", "KeyR",
          "KeyE", "KeyF", "ControlLeft", "ControlRight", "Space",
        ]).catch(() => {{}});
      }}
    }});

    // Tua ngược Return by Death bằng Canvas 2D GPU (không glReadPixels, không nén JPEG trên WASM).
    (function setupRewind() {{
      const MAX_FRAMES = 120;
      const W = 256, H = 144;
      let frames = [];
      let interval = 0.25;
      let overlay = null;
      let rafId = 0;

      function clearOverlay() {{
        if (rafId) {{ cancelAnimationFrame(rafId); rafId = 0; }}
        if (overlay) {{ overlay.remove(); overlay = null; }}
      }}

      window.__vanitasRewind = {{
        reset() {{
          clearOverlay();
          frames = [];
          interval = 0.25;
        }},
        capture() {{
          const src = document.getElementById("canvas");
          if (!src || src.width === 0 || src.height === 0) return interval;
          if (frames.length >= MAX_FRAMES) {{
            frames = frames.filter((_, i) => i % 2 === 0);
            interval *= 2;
          }}
          const snap = document.createElement("canvas");
          snap.width = W;
          snap.height = H;
          snap.getContext("2d", {{ alpha: false }}).drawImage(src, 0, 0, W, H);
          frames.push(snap);
          return interval;
        }},
        play() {{
          clearOverlay();
          if (frames.length < 2) return 0;
          const duration = Math.max(1.4, Math.min(4.8, frames.length / 22));
          overlay = document.createElement("div");
          overlay.style.cssText = "position:fixed;inset:0;z-index:25;pointer-events:none;background:#0a0612;";
          const view = document.createElement("canvas");
          view.width = Math.max(1, window.innerWidth);
          view.height = Math.max(1, window.innerHeight);
          view.style.cssText = "display:block;width:100%;height:100%;";
          const label = document.createElement("div");
          label.textContent = "◀◀   RETURN BY DEATH";
          label.style.cssText = "position:fixed;top:40px;left:48px;font:900 clamp(20px,3.2vw,34px)/1 ui-sans-serif,system-ui,sans-serif;letter-spacing:.12em;color:#efe4ff;text-shadow:0 0 18px rgba(155,95,255,.9),0 3px 10px #000;";
          overlay.appendChild(view);
          overlay.appendChild(label);
          document.body.appendChild(overlay);

          const ctx = view.getContext("2d", {{ alpha: false }});
          const t0 = performance.now();
          let lastIdx = -1;
          function tick(now) {{
            const elapsed = (now - t0) / 1000;
            const p = Math.min(1, elapsed / duration);
            const idx = Math.round((frames.length - 1) * (1 - p));
            if (idx !== lastIdx && frames[idx]) {{
              lastIdx = idx;
              ctx.drawImage(frames[idx], 0, 0, view.width, view.height);
              ctx.fillStyle = "rgba(110, 74, 185, 0.28)";
              ctx.fillRect(0, 0, view.width, view.height);
              ctx.fillStyle = "rgba(255,255,255,0.06)";
              ctx.fillRect(0, (now * 0.55) % view.height, view.width, 6);
            }}
            if (p < 1) {{
              rafId = requestAnimationFrame(tick);
            }} else {{
              rafId = 0;
            }}
          }}
          rafId = requestAnimationFrame(tick);
          return duration;
        }},
      }};
    }})();

    // Intercept fetch để ghép song song các mảnh .wasm/.pck > 19 MiB thành Response chuẩn.
    const nativeFetch = window.fetch.bind(window);
    const totalSplitBytes = Object.values(CHUNKS).reduce((acc, info) => acc + info.size, 0);
    let loadedSplitBytes = 0;

    async function fetchJoined(entry, mime) {{
      const buffers = await Promise.all(entry.parts.map(async (part) => {{
        const res = await nativeFetch("./" + part + "?v=" + VERSION);
        if (!res.ok) throw new Error("Không tải được " + part + " (HTTP " + res.status + ")");
        const buf = await res.arrayBuffer();
        loadedSplitBytes += buf.byteLength;
        const pct = Math.min(100, Math.round((loadedSplitBytes / Math.max(1, totalSplitBytes)) * 100));
        barFill.style.width = pct + "%";
        statusText.textContent = "Đang tải dữ liệu game... " + pct + "%";
        return new Uint8Array(buf);
      }}));
      const merged = new Uint8Array(entry.size);
      let offset = 0;
      for (const b of buffers) {{
        merged.set(b, offset);
        offset += b.byteLength;
      }}
      return new Response(merged, {{
        status: 200,
        headers: {{
          "Content-Type": mime,
          "Content-Length": String(entry.size),
        }},
      }});
    }}

    window.fetch = function (input, init) {{
      const url = typeof input === "string" ? input : (input && input.url) || "";
      for (const name of Object.keys(CHUNKS)) {{
        if (url.endsWith("/" + name) || url === name || url.endsWith(name)) {{
          const mime = name.endsWith(".wasm") ? "application/wasm" : "application/octet-stream";
          return fetchJoined(CHUNKS[name], mime);
        }}
      }}
      return nativeFetch(input, init);
    }};
  }})();
  </script>
  <script src="./index.js?v={version}"></script>
  <script>
  // Khóa DPR = 1 trên web để tránh màn HiDPI nhân 2x–4x số pixel WebGL2.
  try {{ Object.defineProperty(window, "devicePixelRatio", {{ get: () => 1 }}); }} catch (_) {{}}
  (function () {{
    const GODOT_CONFIG = {json.dumps(godot_config)};
    const engine = new Engine(GODOT_CONFIG);
    const statusOverlay = document.getElementById("status");
    const statusText = document.getElementById("status-text");
    const statusNotice = document.getElementById("status-notice");
    const barFill = document.getElementById("bar-fill");

    function fail(err) {{
      console.error(err);
      statusNotice.style.display = "block";
      statusNotice.textContent = err instanceof Error ? err.message : String(err);
      statusText.textContent = "Không thể khởi chạy game.";
    }}

    const missing = Engine.getMissingFeatures({{ threads: false }});
    if (missing.length !== 0) {{
      fail("Trình duyệt thiếu tính năng bắt buộc:\\n" + missing.join("\\n"));
      return;
    }}

    engine.startGame({{
      onProgress: function (current, total) {{
        if (current > 0 && total > 0) {{
          const pct = Math.min(100, Math.round((current / total) * 100));
          barFill.style.width = pct + "%";
          statusText.textContent = "Đang khởi tạo Đền Tro... " + pct + "%";
        }}
      }},
    }}).then(() => {{
      statusOverlay.remove();
      document.getElementById("canvas").focus();
    }}, fail);
  }})();
  </script>
</body>
</html>
"""


def main() -> None:
    files = collect_dependencies()
    print(f"Đã gom {len(files)} file dependency cho cảnh Đền Tro.")
    write_export_presets(files)

    if OUT_DIR.exists():
        shutil.rmtree(OUT_DIR)
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    cmd = [
        "godot",
        "--headless",
        "--path",
        str(ROOT),
        "--export-release",
        "Web Subaru",
        str(OUT_DIR / "index.html"),
    ]
    print("Đang xuất Godot Web Release...")
    res = subprocess.run(cmd, cwd=ROOT)
    if res.returncode != 0:
        sys.exit(res.returncode)

    # Xóa các file rác không cần cho static deploy (giữ index.js, index.wasm*, index.pck*, worklets)
    for unwanted in ("index.apple-touch-icon.png", "index.icon.png", "index.png", "index.service.worker.js", "index.offline.html"):
        p = OUT_DIR / unwanted
        if p.exists():
            p.unlink()

    file_sizes: dict[str, int] = {}
    for target_name in ("index.wasm", "index.pck"):
        p = OUT_DIR / target_name
        if p.exists():
            file_sizes[target_name] = p.stat().st_size

    manifest: dict[str, dict] = {}
    for target_name in ("index.wasm", "index.pck"):
        p = OUT_DIR / target_name
        if not p.exists():
            continue
        split_res = split_large_file(p)
        if split_res is not None:
            parts, orig_size = split_res
            manifest[target_name] = {"parts": parts, "size": orig_size}
            print(f"Đã chia {target_name} ({orig_size / 1024 / 1024:.2f} MiB) -> {parts}")

    ver_seed = "|".join(f"{p.name}:{sha8(p)}" for p in sorted(OUT_DIR.iterdir()) if p.is_file() and p.name != "index.html")
    version = hashlib.sha256(ver_seed.encode()).hexdigest()[:10]

    (OUT_DIR / "index.html").write_text(build_html(manifest, file_sizes, version), encoding="utf-8")
    (OUT_DIR / "_headers").write_text(
        """/index.html
  Cache-Control: no-cache

/index.wasm.part*
  Content-Type: application/octet-stream
  Cache-Control: public, max-age=31536000, immutable

/index.pck*
  Content-Type: application/octet-stream
  Cache-Control: no-cache

/index.js
  Cache-Control: public, max-age=31536000, immutable
""",
        encoding="utf-8",
    )

    print("\n=== KẾT QUẢ XUẤT BUILD/WEB-SUBARU ===")
    total = 0
    for f in sorted(OUT_DIR.iterdir()):
        if f.is_file():
            sz = f.stat().st_size
            total += sz
            flag = "  [VƯỢT 25 MiB!]" if sz > 25 * 1024 * 1024 else ""
            print(f"  {sz / 1024 / 1024:6.2f} MiB  {f.name}{flag}")
    print(f"Tổng dung lượng: {total / 1024 / 1024:.2f} MiB (version={version})")


if __name__ == "__main__":
    main()
