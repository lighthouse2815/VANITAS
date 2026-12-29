# Agent Sprite Forge cho VANITAS

[Agent Sprite Forge](https://github.com/0x0funky/agent-sprite-forge) được cài
ở máy phát triển, ngoài repository. Game vẫn chỉ cần Godot để chạy.

## Bản cài

- Revision nguồn: `76e432ef1901038731ef4404508fe63ab9468342`.
- Năm skill trong `~/.codex/skills/`: `generate2dsprite`, `video2dsprite`,
  `generate2dmap`, `generate2dmedia`, `codeart2d`. Giữ chúng cạnh nhau vì các
  script tham chiếu chéo bằng đường dẫn tương đối.
- Python riêng: `~/.local/share/agent-sprite-forge/.venv/bin/python`.
- Dependency đã cài: NumPy 2.6.0, Pillow 13.0.0, SciPy 1.18.1.
- Metadata nguồn, requirements và báo cáo chẩn đoán nằm trong
  `~/.local/share/agent-sprite-forge/`; không chứa trong bản game.

Codex nạp skill từ lượt tiếp theo; nếu phiên CLI đang mở chưa nhận skill,
mở phiên mới. Ví dụ yêu cầu:

```text
Dùng $generate2dsprite với hiệp sĩ VANITAS hiện có làm tham chiếu.
Chuẩn bị các tư thế chính cho đòn chém bằng imagegen, không cần video.
Xuất bản xem trước vào art_source/proposals/<tên-mới>/ để tôi duyệt.
```

## Chạy công cụ

Từ thư mục dự án, dùng Python của môi trường riêng; không cần cài dependency
vào Python hệ thống hoặc tạo wrapper cho từng script.

```bash
source "$HOME/.local/share/agent-sprite-forge/.venv/bin/activate"
python "$HOME/.codex/skills/generate2dmedia/scripts/forge_doctor.py" --host-tools image_gen image_edit
python "$HOME/.codex/skills/generate2dsprite/scripts/painted_motion.py" --help
python "$HOME/.codex/skills/generate2dsprite/scripts/export_engine.py" --help
deactivate
```

Lệnh chẩn đoán trên không sinh ảnh hoặc video. Ảnh mới/chỉnh sửa dùng imagegen
theo quy tắc dự án; asset hiện có có thể được xử lý bằng các script của Forge.
Đọc `SKILL.md` tương ứng trước khi chọn tham số cho từng công đoạn.

## Khả năng đã kiểm tra

- Chẩn đoán nhận đủ năm skill, các module dùng chung khớp nhau; import được
  NumPy, Pillow và SciPy trong môi trường riêng.
- Có FFmpeg, Blender, Aseprite; Codex CLI đã đăng nhập bằng tài khoản ChatGPT.
- Có công cụ imagegen của phiên làm việc để tạo/chỉnh ảnh. Tuyến sinh ảnh
  qua CLI chưa được xác minh bằng một lần tạo ảnh thực tế.
- Chưa có tuyến sinh video. Có thể làm animation bằng tư thế chính và frame
  trung gian từ ảnh, hoặc xử lý clip được người dùng cung cấp.
- Chưa cài `resvg-py`, dependency tùy chọn cho nhánh vẽ SVG của `codeart2d`.
- Chưa tạo asset mẫu hoặc kiểm chứng đầu ra export trong Godot ở lần cài này.

Mọi asset mới/chỉnh sửa phải vào một thư mục mới trong `art_source/proposals/`,
có bản xem trước và `REVIEW.md` ghi **CHỜ NGƯỜI DÙNG DUYỆT**. Chỉ tích hợp
runtime và commit/push bộ hình sau khi người dùng duyệt trong chat chính.

## Cài lại trên máy khác

Dùng bộ `skill-installer` có sẵn của Codex; các thư mục skill đích phải chưa
tồn tại. Nếu Codex dùng thư mục khác, thay đường dẫn `~/.codex` tương ứng.

```bash
python3 "$HOME/.codex/skills/.system/skill-installer/scripts/install-skill-from-github.py" \
  --repo 0x0funky/agent-sprite-forge \
  --ref 76e432ef1901038731ef4404508fe63ab9468342 --method git \
  --path skills/generate2dsprite skills/video2dsprite skills/generate2dmap skills/generate2dmedia skills/codeart2d
python3 -m venv "$HOME/.local/share/agent-sprite-forge/.venv"
"$HOME/.local/share/agent-sprite-forge/.venv/bin/python" -m pip install \
  -r https://raw.githubusercontent.com/0x0funky/agent-sprite-forge/76e432ef1901038731ef4404508fe63ab9468342/requirements.txt
```

Đây là dependency của công cụ biên tập, không thêm vào runtime của VANITAS.
Không cần API key để dùng imagegen của phiên làm việc.
