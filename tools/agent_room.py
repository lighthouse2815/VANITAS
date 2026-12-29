"""Local, read-only discussion viewer. Uses Python's standard library only."""

import argparse
import json
import os
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STATE = ROOT / ".godot" / "agent-room" / "discussion.json"
PAGE = Path(__file__).with_name("agent_room.html")


def read_state():
    if STATE.exists():
        return json.loads(STATE.read_text())
    return {"topic": "VANITAS", "status": "Chưa bắt đầu", "messages": []}


def write_state(state):
    STATE.parent.mkdir(parents=True, exist_ok=True)
    temporary = STATE.with_suffix(".tmp")
    temporary.write_text(json.dumps(state, ensure_ascii=False, indent=2) + "\n")
    os.replace(temporary, STATE)


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.headers.get("Host") not in {
            f"127.0.0.1:{self.server.server_port}",
            f"localhost:{self.server.server_port}",
        }:
            self.send_error(403)
            return
        if self.path == "/":
            body = PAGE.read_bytes()
            mime = "text/html; charset=utf-8"
        elif self.path == "/api/discussion":
            body = json.dumps(read_state(), ensure_ascii=False).encode()
            mime = "application/json; charset=utf-8"
        else:
            self.send_error(404)
            return
        self.send_response(200)
        self.send_header("Content-Type", mime)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("X-Frame-Options", "DENY")
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *_args):
        pass


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="action", required=True)
    serve = sub.add_parser("serve")
    serve.add_argument("--port", type=int, default=8765)
    start = sub.add_parser("start")
    start.add_argument("topic")
    status = sub.add_parser("status")
    status.add_argument("text")
    post = sub.add_parser("post")
    post.add_argument("--speaker", choices=["Codex", "Gemini", "Điều phối"], required=True)
    post.add_argument("--file", type=Path, required=True)
    args = parser.parse_args()
    if args.action == "serve":
        server = ThreadingHTTPServer(("127.0.0.1", args.port), Handler)
        print(f"Phòng trao đổi: http://127.0.0.1:{server.server_port}", flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass
        finally:
            server.server_close()
        return
    state = read_state()
    if args.action == "start":
        if state["messages"]:
            stamp = datetime.now(timezone.utc).strftime("%Y%m%d-%H%M%S-%f")
            STATE.with_name(f"discussion-{stamp}.json").write_text(
                json.dumps(state, ensure_ascii=False, indent=2) + "\n"
            )
        state = {"topic": args.topic, "status": "Đang chuẩn bị", "messages": []}
    elif args.action == "status":
        state["status"] = args.text
    elif args.action == "post":
        state["messages"].append({
            "speaker": args.speaker,
            "time": datetime.now(timezone.utc).isoformat(),
            "text": args.file.read_text().strip(),
        })
    write_state(state)


if __name__ == "__main__":
    main()
