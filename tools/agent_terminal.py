"""Chat or work with Codex and Gemini, displaying public CLI tool events."""

import argparse
import curses
import json
import os
import queue
import re
import shlex
import signal
import subprocess
import threading
import time
import textwrap
import tomllib
from collections import deque
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LOGS = ROOT / ".godot" / "agent-room"
TARGETS = ("Cả hai", "Codex", "Gemini")
RULES = """Bạn tham gia phòng chat VANITAS cùng người dùng và AI khác.
Chỉ thảo luận/đọc source trong dự án. Không sửa file, không chạy test, không
commit/push, không cài gói, không truy cập credential, không gọi agent phụ.
Asset chỉ được ghép sau khi người dùng duyệt trong cuộc chat chính với Codex.
Khi được hỏi về source, dùng tool đọc đúng đoạn liên quan; không giả vờ gọi tool.
Trả lời tiếng Việt gọn, tối đa 180 từ, chỉ nêu kết quả/đề xuất công khai.
Không tiết lộ suy luận nội bộ. Người điều phối quyết định việc áp dụng thay đổi.
"""
WORK_RULES = """Bạn đang làm việc thật trong dự án Godot VANITAS cùng một AI khác.
Hãy đọc implementation rồi thực hiện phần việc thuộc phạm vi của mình bằng tool,
không chỉ trả lời kế hoạch. Hai AI dùng chung thư mục; giữ nguyên thay đổi chưa
commit của người khác, không đổi branch, reset, stash hoặc tạo worktree.
Không chạy/viết test tự động. Có thể kiểm tra cú pháp/import/build phù hợp;
chỉ Codex chạy Godot import/build, Gemini không chạy Godot đồng thời.
Không tự cài dependency, đọc credential, gọi agent phụ hoặc gửi tin bên ngoài.
Không commit/push trong lượt worker này để tránh dùng chung Git index;
điều phối viên rà diff rồi commit/push code riêng, giữ asset nháp chưa duyệt.
Không xóa asset/file có sẵn; không thay asset runtime hoặc ghép proposal vào game.
Không tải nhạc có bản quyền; không tái tạo giai điệu/hook của tác phẩm có bản quyền.
Ảnh bitmap mới/chỉnh sửa cần công cụ imagegen; nếu không có công cụ cần thiết
thì báo blocker cụ thể, không tạo ảnh/âm thanh giả để tuyên bố hoàn thành.
Nhạc mới dùng công cụ Sound nếu có; không tự lấy nhạc từ nguồn ngoài hoặc
đổi sang dịch vụ/tổng hợp nhạc bằng code. Thiếu công cụ thì bàn giao điều phối.
Trả lời tiếng Việt gọn: file đã sửa, kiểm tra đã làm, điểm chờ điều phối/người dùng.
Chỉ thông điệp công khai, không tiết lộ suy luận nội bộ.
"""
WORK_SCOPES = {
    "Codex": """Tuyến CODE: chỉ sửa scripts/, scenes/, tools/, docs/, README.md,
project.godot theo yêu cầu. Có thể viết đầu ra kỹ thuật tạm trong .godot/.
Không sửa assets/ hoặc art_source/, không áp patch asset đang chờ duyệt.
Nếu nhiệm vụ chỉ cần asset, báo không có phần code cần sửa thay vì bịa việc.
""",
    "Gemini": """Tuyến ASSET: chỉ ghi bản nháp trong art_source/proposals/.
Được đọc source và asset hiện tại để hiểu giao diện. Dùng Aseprite/Blender
đã có khi cần, lưu nguồn/bản xem trước và mô tả REVIEW.md trong proposal.
Không sửa scripts/, scenes/, tools/, assets/, project.godot, README.md hoặc docs/.
Không ghi đè proposal đang có; tạo tên mới cho bản thay thế. Nếu nhiệm vụ chỉ
cần code, báo không có phần asset thay vì tự sửa code hoặc bịa asset.
Mọi proposal phải ghi rõ CHỜ NGƯỜI DÙNG DUYỆT, không tự tích hợp hay commit.
""",
}


def clean(value):
    text = value if isinstance(value, str) else json.dumps(value, ensure_ascii=False)
    text = re.sub(r"\x1b\[[0-?]*[ -/]*[@-~]", "", text)
    text = "".join(c for c in text if c.isprintable() or c in "\n\t")
    text = re.sub(r"(?i)(bearer\s+)[\w.\-/+=]+", r"\1[ẩn]", text)
    text = re.sub(r'(?i)((?:api[_-]?key|password|access[_-]?token|secret)["\s]*[:=]\s*)[^\s,}]+', r'\1[ẩn]', text)
    return text[:5000] + ("\n… kết quả được rút gọn" if len(text) > 5000 else "")


def sender_label(who, settings=None):
    if settings is None:
        return who
    model = settings.get("model") or "CLI mặc định"
    effort = settings.get("effort") or "mức mặc định"
    if who == "Gemini" and model.endswith("-" + effort):
        model = model[:-(len(effort) + 1)]
    if model.startswith("gpt-"):
        model = "GPT-" + model[4:]
    return f"{who} · {model} {effort}"


class Room:
    def __init__(self, echo=False):
        LOGS.mkdir(parents=True, exist_ok=True)
        self.log = LOGS / ("terminal-" + datetime.now().strftime("%Y%m%d-%H%M%S-%f") + ".jsonl")
        self.events = []
        self.history = deque(maxlen=8)
        self.status = {"Codex": "Chờ", "Gemini": "Chờ"}
        self.settings = {"Codex": {"model": None, "effort": None},
                         "Gemini": {"model": None, "effort": "low"}}
        self.catalog = {"Codex": {}, "Gemini": {}}
        self.active_settings = {}
        self.active_modes = {}
        self.running_since = {}
        self.models_ready = threading.Event()
        self.lock = threading.Lock()
        self.tasks = queue.Queue()
        self.cancel = threading.Event()
        self.closing = threading.Event()
        self.processes = {}
        self.rounds = 2
        self.mode = "chat"
        self.round_label = ""
        self.busy = False
        self.echo = echo
        threading.Thread(target=self.load_models, daemon=True).start()
        self.worker = threading.Thread(target=self.work, daemon=True)
        self.worker.start()

    def emit(self, who, kind, text):
        event = {"time": datetime.now().strftime("%H:%M:%S"), "who": who,
                 "kind": kind, "text": clean(text)}
        if who in self.settings:
            event.update(self.active_settings.get(who, self.settings[who]))
            if self.round_label:
                event["round"] = self.round_label
            event["mode"] = self.active_modes.get(who, self.mode)
        with self.lock:
            self.events.append(event)
            with self.log.open("a") as output:
                output.write(json.dumps(event, ensure_ascii=False) + "\n")
            if self.echo:
                label = sender_label(who, event if who in self.settings else None)
                print(f"{event['time']} {label} [{kind}]\n{event['text']}\n", flush=True)

    def submit(self, text, target):
        if not self.models_ready.is_set():
            self.emit("Phòng", "LƯU Ý", "Đang đọc cấu hình model. Hãy gửi lại sau khi danh sách đã sẵn sàng.")
            return
        self.emit("Bạn", "CHAT", text)
        self.tasks.put((text, target, {agent: value.copy() for agent, value in self.settings.items()}, self.rounds, self.mode))

    def load_models(self):
        def cli(command):
            return subprocess.run(command, cwd=ROOT, capture_output=True, text=True,
                                  timeout=12, check=True).stdout

        try:
            codex_home = Path(os.environ.get("CODEX_HOME", Path.home() / ".codex"))
            path = codex_home / "config.toml"
            config = tomllib.loads(path.read_text()) if path.exists() else {}
            profile = config.get("profiles", {}).get(config.get("profile"), {})
            config.update(profile)
            self.settings["Codex"] = {"model": config.get("model"),
                                      "effort": config.get("model_reasoning_effort")}
            models = json.loads(cli(["codex", "debug", "models", "--bundled"]))
            self.catalog["Codex"] = {
                model["slug"]: [level["effort"] for level in model.get("supported_reasoning_levels", [])]
                for model in models.get("models", [])
            }
            model = self.settings["Codex"]["model"]
            if not self.settings["Codex"]["effort"]:
                self.settings["Codex"]["effort"] = next(
                    (m.get("default_reasoning_level") for m in models.get("models", []) if m["slug"] == model), None)
        except (OSError, ValueError, subprocess.SubprocessError, TypeError, KeyError, AttributeError):
            self.emit("Phòng", "LƯU Ý", "Không đọc đủ cấu hình Codex; các mục chưa biết sẽ ghi CLI mặc định.")
        try:
            for line in cli(["agy", "models"]).splitlines():
                model = line.split("\t", 1)[0]
                if re.fullmatch(r"[a-zA-Z0-9_.:/-]+", model):
                    base, _, suffix = model.rpartition("-")
                    self.catalog["Gemini"][model] = [suffix] if suffix in {"low", "medium", "high", "xhigh", "max"} else []
            result = json.loads(cli(["agy", "--effort", "low", "--output-format", "json", "-p", "/model"]))
            data = result.get("command", {}).get("data", {})
            self.settings["Gemini"] = {"model": data.get("id"), "effort": data.get("effort", "low")}
        except (OSError, ValueError, subprocess.SubprocessError, TypeError, KeyError, AttributeError):
            self.emit("Phòng", "LƯU Ý", "Không đọc được model agy; đang dùng CLI mặc định với effort low.")
        path = LOGS / "terminal-settings.json"
        try:
            saved = json.loads(path.read_text()) if path.exists() else {}
            if not isinstance(saved, dict):
                raise ValueError("Invalid settings")
            for agent in TARGETS[1:]:
                value = saved.get(agent, {})
                if not isinstance(value, dict):
                    continue
                if value.get("model") in self.catalog[agent]:
                    try:
                        self.set_model(agent, value["model"], value.get("effort"), save=False)
                    except ValueError:
                        self.emit(agent, "LƯU Ý", "Mức đã lưu không còn hợp lệ; giữ mặc định.")
        except (OSError, ValueError, TypeError):
            self.emit("Phòng", "LƯU Ý", "Bỏ qua lựa chọn model đã lưu vì không còn hợp lệ.")
        self.models_ready.set()
        for agent in TARGETS[1:]:
            self.emit(agent, "THÀNH VIÊN", self.model_label(agent))

    def model_label(self, agent, active=False):
        value = self.active_settings.get(agent, self.settings[agent]) if active else self.settings[agent]
        return f"{value['model'] or 'CLI mặc định'} · {value['effort'] or 'mức CLI mặc định'}"

    def set_model(self, agent, model, effort=None, save=True):
        if model not in self.catalog[agent]:
            raise ValueError("Model chưa có trong danh sách. Gõ /models " + agent.lower())
        levels = self.catalog[agent][model]
        if agent == "Gemini":
            if effort:
                base, _, _suffix = model.rpartition("-")
                candidate = base + "-" + effort
                if candidate != model and candidate not in self.catalog[agent]:
                    raise ValueError("Model Gemini này không có mức " + effort)
                model = candidate
            levels = self.catalog[agent][model]
            effort = effort or (levels[0] if levels else None)
        else:
            effort = effort or self.settings[agent]["effort"]
            if effort not in levels:
                raise ValueError("Mức hỗ trợ: " + ", ".join(levels))
        self.settings[agent] = {"model": model, "effort": effort}
        if save:
            path = LOGS / "terminal-settings.json"
            temporary = path.with_suffix(".tmp")
            temporary.write_text(json.dumps(self.settings, indent=2) + "\n")
            os.replace(temporary, path)

    def configure(self, message):
        try:
            parts = shlex.split(message)
            if not self.models_ready.is_set():
                raise ValueError("Đang đọc danh sách model, hãy thử lại sau.")
            if parts[0] == "/models":
                if len(parts) > 2:
                    raise ValueError("Cách dùng: /models [codex|gemini]")
                agents = TARGETS[1:] if len(parts) == 1 else (parts[1].capitalize(),)
                for agent in agents:
                    if agent not in self.catalog:
                        raise ValueError("Chọn codex hoặc gemini.")
                    listing = "\n".join(f"{model}: {', '.join(levels) or 'CLI mặc định'}" for model, levels in self.catalog[agent].items())
                    self.emit(agent, "MODELS", listing or "Chưa đọc được danh sách.")
            elif parts == ["/model"]:
                for agent in TARGETS[1:]:
                    self.emit(agent, "CẤU HÌNH", "Lượt tiếp theo: " + self.model_label(agent) +
                              ("\nLượt đang chạy: " + self.model_label(agent, active=True) if agent in self.active_settings else ""))
            else:
                if parts[0] == "/model" and len(parts) in {3, 4}:
                    agent, model = parts[1].capitalize(), parts[2]
                    effort = parts[3] if len(parts) == 4 else None
                elif parts[0] == "/effort" and len(parts) == 3:
                    agent, effort = parts[1].capitalize(), parts[2]
                    model = self.settings.get(agent, {}).get("model")
                else:
                    raise ValueError("Cách dùng: /model codex MODEL [MỨC] hoặc /effort gemini low")
                if agent not in self.settings:
                    raise ValueError("Chọn codex hoặc gemini.")
                self.set_model(agent, model, effort)
                self.emit(agent, "CẤU HÌNH", "Đã lưu cho tin nhắn gửi sau: " + self.model_label(agent))
        except (ValueError, OSError) as error:
            self.emit("Phòng", "LƯU Ý", str(error))

    def stop(self):
        self.cancel.set()
        while True:
            try:
                self.tasks.get_nowait()
                self.tasks.task_done()
            except queue.Empty:
                break
        with self.lock:
            processes = list(self.processes.values())
        for process in processes:
            if process.poll() is None:
                try:
                    os.killpg(process.pid, signal.SIGTERM)
                except ProcessLookupError:
                    pass
        self.emit("Phòng", "DỪNG", "Đã yêu cầu dừng tác vụ và bỏ các tin đang đợi.")

    def work(self):
        while not self.closing.is_set():
            try:
                text, target, settings, rounds, mode = self.tasks.get(timeout=0.2)
            except queue.Empty:
                continue
            self.cancel.clear()
            self.busy = True
            self.history.append(("Bạn", text))
            agents = ("Codex", "Gemini") if target == "Cả hai" else (target,)
            def answer(agent, history, directive, execution_mode):
                try:
                    return self.run_agent(agent, settings[agent], history, directive, execution_mode)
                except Exception as error:
                    self.status[agent] = "Lỗi"
                    self.emit(agent, "LỖI", str(error))
                    return None
                finally:
                    self.active_settings.pop(agent, None)
                    self.active_modes.pop(agent, None)
                    self.running_since.pop(agent, None)

            try:
                count = rounds if len(agents) == 2 else 1
                with ThreadPoolExecutor(max_workers=len(agents)) as pool:
                    for index in range(count):
                        if self.cancel.is_set() or self.closing.is_set():
                            break
                        history = tuple(self.history)
                        execution_mode = "work" if mode == "work" and index == 0 else "chat"
                        if execution_mode == "work":
                            directive = "Thực hiện yêu cầu mới nhất ngay trong phạm vi tuyến của mình. Nêu các file thật đã sửa và phần cần bàn giao cho AI còn lại. Không chờ phản hồi AI khác trước khi làm phần độc lập."
                        elif mode == "work":
                            directive = "Rà soát kết quả công việc và diff hiện tại của cả hai tuyến, phản hồi phần giao nhau hoặc lỗi. Vòng này chỉ review, không sửa file, không chạy test. Nêu rõ asset đang chờ người dùng duyệt; code cần được điều phối viên kiểm tra và commit riêng."
                        elif len(agents) == 1:
                            directive = "Trả lời trực tiếp yêu cầu mới nhất của người dùng."
                        elif index == 0:
                            directive = "Vòng 1: trả lời độc lập yêu cầu của người dùng. AI còn lại đang trả lời song song và bạn chưa nhận câu trả lời mới của họ. Không chờ hoặc giả lập ý kiến của AI khác."
                        else:
                            directive = "Phản hồi trực tiếp ý kiến của AI còn lại ở vòng trước: điểm đồng ý, điểm cần sửa hoặc bổ sung, và kết luận riêng. Có thể giữ bất đồng có căn cứ, không bắt buộc đồng thuận. Không nhận vai cấp trên hoặc cấp dưới."
                        phase = ("làm việc" if index == 0 else "review") if mode == "work" else ("độc lập" if index == 0 else "phản hồi nhau")
                        self.round_label = f"Vòng {index + 1}/{count} · {phase}"
                        self.emit("Phòng", "VÒNG", self.round_label)
                        futures = {agent: pool.submit(answer, agent, history, directive, execution_mode) for agent in agents}
                        replies = {agent: future.result() for agent, future in futures.items()}
                        for agent in agents:
                            if replies[agent]:
                                self.history.append((agent, replies[agent]))
                        if self.cancel.is_set() or self.closing.is_set():
                            break
                        if any(not replies[agent] for agent in agents):
                            self.emit("Phòng", "LƯU Ý", "Dừng trao đổi vì một AI chưa trả lời thành công; không chuyển tiếp câu trả lời bị thiếu.")
                            break
            except Exception as error:
                self.emit("Phòng", "LỖI", str(error))
            self.round_label = ""
            self.busy = False
            self.tasks.task_done()

    def run_agent(self, agent, settings, history, directive, mode="chat"):
        if self.cancel.is_set() or self.closing.is_set():
            return None
        transcript = "\n\n".join(f"{who}: {text if who == 'Bạn' else text[:2200]}" for who, text in history)
        rules = WORK_RULES + WORK_SCOPES[agent] if mode == "work" else RULES
        prompt = rules + f"\nBạn là {agent}. {directive}\n\nHỘI THOẠI GẦN NHẤT:\n" + transcript[-11000:]
        timeout = 600 if mode == "work" else 180
        if agent == "Codex":
            command = ["codex", "--ask-for-approval", "never", "exec", "--ephemeral", "--sandbox",
                       "workspace-write" if mode == "work" else "read-only",
                       "--no-subagents", "--reasoning-summary", "none", "--verbosity", "low",
                       "--web-search", "disabled", "--json", "-"]
        else:
            command = ["agy", "--mode", "accept-edits" if mode == "work" else "plan", "--print-timeout",
                       f"{timeout}s", "--output-format", "stream-json", "-p", prompt]
        for option in ("model", "effort"):
            if settings[option]:
                index = 1 if agent == "Gemini" else len(command) - 1
                command[index:index] = ["--" + option, settings[option]]
        self.active_settings[agent] = settings
        self.active_modes[agent] = mode
        self.running_since[agent] = time.monotonic()
        self.status[agent] = "Đang làm việc"
        detail = ("Được sửa code trong dự án." if agent == "Codex" else "Được tạo bản nháp asset, chờ duyệt.") if mode == "work" else "Chỉ đọc/thảo luận."
        self.emit(agent, "BẮT ĐẦU", self.model_label(agent, active=True) + "\n" + detail)
        process = subprocess.Popen(command, cwd=ROOT, stdin=subprocess.PIPE,
                                   stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                                   text=True, start_new_session=True)
        with self.lock:
            self.processes[agent] = process
        deadline = time.monotonic() + timeout

        def watchdog():
            while process.poll() is None:
                if self.cancel.is_set() or self.closing.is_set() or time.monotonic() > deadline:
                    try:
                        os.killpg(process.pid, signal.SIGTERM)
                        process.wait(timeout=3)
                    except subprocess.TimeoutExpired:
                        try:
                            os.killpg(process.pid, signal.SIGKILL)
                        except ProcessLookupError:
                            pass
                    except ProcessLookupError:
                        pass
                    return
                time.sleep(0.15)

        threading.Thread(target=watchdog, daemon=True).start()
        reply = ""
        try:
            if agent == "Codex":
                process.stdin.write(prompt)
            process.stdin.close()
            for line in process.stdout:
                try:
                    event = json.loads(line)
                except ValueError:
                    continue
                message = self.public_event(agent, event)
                if message:
                    reply = message
            code = process.wait()
        finally:
            if process.poll() is None:
                try:
                    os.killpg(process.pid, signal.SIGTERM)
                except ProcessLookupError:
                    pass
            process.stdout.close()
            with self.lock:
                self.processes.pop(agent, None)
        if self.cancel.is_set():
            self.status[agent] = "Đã dừng"
            return None
        elif time.monotonic() > deadline:
            self.status[agent] = "Hết thời gian"
            self.emit(agent, "LỖI", f"Đã dừng sau giới hạn {timeout} giây; thay đổi đã ghi vẫn được giữ để kiểm tra.")
            return None
        elif code != 0:
            self.status[agent] = "Lỗi"
            self.emit(agent, "LỖI", f"CLI thoát mã {code}; kiểm tra đăng nhập/quyền của CLI.")
            return None
        elif not reply:
            self.status[agent] = "Chưa có trả lời"
            self.emit(agent, "LƯU Ý", "CLI kết thúc nhưng chưa nhận được phản hồi công khai.")
        else:
            self.status[agent] = "Xong"
            self.emit(agent, "XONG", "Đã hoàn tất lượt trao đổi.")
        return reply

    def public_event(self, agent, event):
        # Allowlist public event types. Reasoning/thinking and unknown fields are discarded.
        if agent == "Gemini":
            if event.get("event") == "step_update":
                step = event.get("step_update", {})
                tool = step.get("tool_info", {})
                if step.get("tool_name") and isinstance(tool, dict):
                    name = step["tool_name"]
                    if "duration_seconds" in step or "output" in tool:
                        self.emit(agent, "KẾT QUẢ", name + "\n" + clean(tool.get("output", "Đã xong")))
                        self.status[agent] = "Đang làm việc"
                    else:
                        self.emit(agent, "TOOL", name + "\n" + clean(tool.get("parameters", {})))
                        self.status[agent] = "Tool: " + name
            elif event.get("event") == "result":
                result = event.get("result", {})
                if result.get("status") == "SUCCESS" and isinstance(result.get("response"), str):
                    self.emit(agent, "TRẢ LỜI", result["response"])
                    return clean(result["response"])
            return None
        kind = event.get("type")
        item = event.get("item", {})
        item_type = item.get("type")
        if kind == "item.started" and item_type == "command_execution":
            self.emit(agent, "TOOL", item.get("command", "Chạy lệnh"))
            self.status[agent] = "Đang chạy lệnh"
        elif kind == "item.completed" and item_type == "command_execution":
            self.emit(agent, "KẾT QUẢ", f"Exit {item.get('exit_code')}\n" + clean(item.get("aggregated_output", "")))
            self.status[agent] = "Đang làm việc"
        elif kind == "item.started" and item_type in {"tool_call", "mcp_tool_call"}:
            name = str(item.get("tool", item.get("name", "Gọi tool")))
            arguments = "\n" + clean(item["arguments"]) if "arguments" in item else ""
            self.emit(agent, "TOOL", name + arguments)
        elif kind == "item.completed" and item_type == "mcp_tool_call":
            self.emit(agent, "KẾT QUẢ", clean(item.get("result", {})))
        elif kind == "item.completed" and item_type == "file_change":
            changes = item.get("changes", [])
            files = "\n".join(str(change.get("path", "")) for change in changes if isinstance(change, dict))
            self.emit(agent, "FILE", str(item.get("status", "Đã sửa file")) + "\n" + files)
        elif kind == "item.completed" and item_type == "agent_message":
            text = item.get("text", "")
            if item.get("phase") == "analysis":
                return None
            commentary = item.get("phase") == "commentary"
            self.emit(agent, "CẬP NHẬT" if commentary else "TRẢ LỜI", text)
            return None if commentary else clean(text)
        elif kind in {"error", "turn.failed"}:
            self.emit(agent, "LỖI", event.get("message", event.get("error", "Lượt gọi thất bại")))
        return None


def screen(window, room):
    curses.raw()
    curses.curs_set(1)
    curses.use_default_colors()
    for index, color in enumerate((curses.COLOR_CYAN, curses.COLOR_MAGENTA,
                                   curses.COLOR_GREEN, curses.COLOR_YELLOW), 1):
        curses.init_pair(index, color, -1)
    try:
        curses.mousemask(curses.BUTTON4_PRESSED | getattr(curses, "BUTTON5_PRESSED", 0))
        curses.mouseinterval(0)
    except curses.error:
        pass
    window.timeout(100)
    target = 0
    text = ""
    view_end = None
    show_tools = False
    render_key = None
    lines = []

    def put(y, x, value, style=0):
        height, width = window.getmaxyx()
        if 0 <= y < height and 0 <= x < width:
            try:
                window.addnstr(y, x, value, max(0, width - x - 1), style)
            except curses.error:
                pass

    def scroll(amount, available):
        nonlocal view_end
        bottom = len(lines) if view_end is None else view_end
        bottom = max(min(available, len(lines)), min(len(lines), bottom + amount))
        view_end = None if bottom >= len(lines) else bottom

    while not room.closing.is_set():
        height, width = window.getmaxyx()
        available = max(1, height - 7)
        window.erase()
        title = "VANITAS · " + ("LÀM VIỆC" if room.mode == "work" else "CHAT")
        if room.round_label:
            title += " · " + room.round_label
        if room.tasks.qsize():
            title += f" · {room.tasks.qsize()} tin đợi"
        put(0, 1, title, curses.A_BOLD)
        if height < 12 or width < 40:
            put(2, 1, "Mở rộng terminal: ít nhất 40 cột, 12 dòng.")
        else:
            with room.lock:
                events = list(room.events)
            key = (len(events), width, show_tools)
            if key != render_key:
                render_key = key
                lines = []
                for event in events:
                    kind = event["kind"]
                    color = 1 if event["who"] == "Codex" else 2 if event["who"] == "Gemini" else 3
                    sender = sender_label(event["who"], event if event["who"] in TARGETS[1:] else None)
                    if not show_tools:
                        if kind in {"BẮT ĐẦU", "XONG", "THÀNH VIÊN", "KẾT QUẢ", "VÒNG"}:
                            continue
                        if kind == "TOOL":
                            summary = event["text"].splitlines()[0] if event["text"] else "Gọi tool"
                            lines.append((f"  ↳ {sender} · {summary}", 0, curses.A_DIM))
                            continue
                    label = f"{sender} · {event['time']}"
                    if kind in {"TOOL", "KẾT QUẢ", "LỖI", "LƯU Ý", "DỪNG"}:
                        label += " · " + kind.lower()
                    lines.append((label, color, curses.A_BOLD))
                    for line in event["text"].splitlines():
                        for part in textwrap.wrap(line.expandtabs(2), max(10, width - 5)) or [""]:
                            lines.append(("  " + part, 0, 0))
                    lines.append(("", 0, 0))
            if view_end is not None:
                view_end = min(len(lines), max(available, view_end))
            bottom = len(lines) if view_end is None else view_end
            for row, (line, color, style) in enumerate(lines[max(0, bottom - available):bottom], 2):
                put(row, 1, line, (curses.color_pair(color) if color else 0) | style)
            activity = []
            for agent in TARGETS[1:]:
                since = room.running_since.get(agent)
                if since is not None:
                    seconds = max(0, int(time.monotonic() - since))
                    duration = f"{seconds // 60}:{seconds % 60:02d}"
                    sender = sender_label(agent, room.active_settings.get(agent, room.settings[agent]))
                    mode_label = "làm việc" if room.active_modes.get(agent) == "work" else "thảo luận"
                    activity.append(f"{sender} · {duration} · {mode_label} · {room.status[agent].lower()}")
            if not room.models_ready.is_set():
                activity.append("Đang đọc cấu hình model…")
            if room.tasks.qsize() and len(activity) < 2:
                activity.append(f"{room.tasks.qsize()} tin đang đợi")
            for row, line in enumerate(activity[:2] or ["Sẵn sàng"], height - 4):
                put(row, 1, line, curses.A_DIM)
            shown = text[-max(1, width - len(TARGETS[target]) - 8):]
            prefix = TARGETS[target] + " > "
            put(height - 2, 1, prefix, curses.color_pair(3))
            put(height - 2, 1 + len(prefix), shown)
            hint = "Tab: chọn AI · /help · F2: tool · cuộn chuột/PgUp/PgDn"
            if view_end is not None:
                hint = f"Lịch sử {max(1, bottom - available + 1)}–{bottom}/{len(lines)} · End: về tin mới"
            elif show_tools:
                hint = "Đang hiện chi tiết tool · F2: thu gọn · End: tin mới"
            put(height - 1, 1, hint, curses.A_DIM)
            window.move(height - 2, min(width - 2, 1 + len(prefix) + len(shown)))
        window.refresh()
        try:
            key = window.get_wch()
        except curses.error:
            continue
        if key == "\t":
            target = (target + 1) % len(TARGETS)
        elif key in ("\n", "\r"):
            message, text = text.strip(), ""
            view_end = None
            if message in {"/quit", "/q"}:
                room.closing.set()
                room.stop()
            elif message == "/stop":
                room.stop()
            elif message and message.split(maxsplit=1)[0] in {"/work", "/chat", "/mode"}:
                parts = message.split(maxsplit=1)
                if parts[0] == "/mode" and len(parts) > 1:
                    room.emit("Phòng", "LƯU Ý", "Gõ /mode để xem chế độ; /work nội dung để giao việc.")
                    continue
                if parts[0] != "/mode":
                    room.mode = parts[0][1:]
                if room.mode == "work":
                    detail = "LÀM VIỆC: Codex sửa code; Gemini chỉ ghi art_source/proposals/ và chờ duyệt. Vòng đầu thực hiện, các vòng sau review. Tối đa 600 giây mỗi lượt làm việc. Sau khi xong, đưa diff về điều phối viên để kiểm tra, commit/push code riêng."
                else:
                    detail = "CHAT: hai AI chỉ đọc/thảo luận, không sửa file; tối đa 180 giây mỗi lượt."
                room.emit("Phòng", "CHẾ ĐỘ", detail + " Chế độ giữ theo lúc gửi, không đổi tác vụ đã xếp hàng. Ctrl+C dừng tiến trình, không hoàn tác file đã ghi.")
                if len(parts) > 1:
                    room.submit(parts[1], TARGETS[target])
            elif message == "/tools":
                show_tools = not show_tools
            elif message.split(" ", 1)[0] == "/rounds":
                value = message.split()
                if len(value) == 2 and value[1] in {"1", "2", "3"}:
                    room.rounds = int(value[1])
                elif len(value) != 1:
                    room.emit("Phòng", "LƯU Ý", "Cách dùng: /rounds 1, 2 hoặc 3.")
                    continue
                room.emit("Phòng", "CẤU HÌNH", f"Cả hai: {room.rounds} vòng, tối đa {room.rounds * 2} lượt AI mỗi tin. Ở /chat: trả lời độc lập rồi phản hồi nhau. Ở /work: thực hiện rồi review. Áp dụng cho tin gửi sau.")
            elif message.split(" ", 1)[0] in {"/models", "/model", "/effort"}:
                room.configure(message)
            elif message == "/help":
                room.emit("Phòng", "HƯỚNG DẪN", "Gõ tin rồi Enter; Tab chọn AI. /work nội dung: bật làm việc và giao việc ngay; /work đứng riêng chỉ đổi chế độ. /chat nội dung: thảo luận; /mode xem chế độ. /rounds 1–3 đặt số vòng. Cuộn chuột/PgUp/PgDn xem lịch sử; End về tin mới; F2 xem tool. /model, /models, /effort đổi cấu hình. Ctrl+C dừng nhưng không hoàn tác file; /quit thoát. Nhật ký: " + str(room.log))
            elif message:
                room.submit(message, TARGETS[target])
        elif key in (curses.KEY_BACKSPACE, "\x7f", "\b"):
            text = text[:-1]
        elif key == curses.KEY_PPAGE:
            scroll(-max(1, available - 1), available)
        elif key == curses.KEY_NPAGE:
            scroll(max(1, available - 1), available)
        elif key == curses.KEY_UP:
            scroll(-3, available)
        elif key == curses.KEY_DOWN:
            scroll(3, available)
        elif key == curses.KEY_HOME:
            view_end = min(available, len(lines))
        elif key == curses.KEY_END:
            view_end = None
        elif key == curses.KEY_MOUSE:
            try:
                state = curses.getmouse()[4]
                if state & curses.BUTTON4_PRESSED:
                    scroll(-3, available)
                elif state & getattr(curses, "BUTTON5_PRESSED", 0):
                    scroll(3, available)
            except curses.error:
                pass
        elif key == curses.KEY_F2:
            show_tools = not show_tools
            view_end = None
        elif key == "\x03":
            room.stop()
        elif isinstance(key, str) and key.isprintable() and len(text) < 4000:
            text += key


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--demo", action="store_true", help="Start a real, read-only source discussion")
    parser.add_argument("--headless", action="store_true", help="Print public events without the interactive UI")
    parser.add_argument("--work", action="store_true", help="Start in work mode; wait for a task before editing")
    args = parser.parse_args()
    if args.demo and args.work:
        parser.error("--demo chỉ dùng chat (chỉ đọc), không thể dùng cùng --work.")
    room = Room(echo=args.headless)
    room.mode = "work" if args.work else "chat"
    room.emit("Phòng", "SẴN SÀNG", "Codex + Gemini · /work để làm việc, /chat để thảo luận. Asset phải chờ duyệt.")
    if args.demo:
        room.models_ready.wait()
        room.submit("Dùng tool đọc 18 dòng đầu scripts/enemy.gd. Cho biết quỷ hiện là node gì và đang có cơ chế đuổi/đánh chưa. Nếu AI khác đã trả lời, đối chiếu với file rồi phản biện ngắn. Không sửa file.", "Cả hai")
    try:
        if args.headless:
            room.tasks.join()
        else:
            curses.wrapper(screen, room)
    except KeyboardInterrupt:
        pass
    finally:
        room.closing.set()
        if room.processes or room.busy:
            room.stop()
        room.worker.join(timeout=4)
        print("Nhật ký công khai:", room.log)


if __name__ == "__main__":
    main()
