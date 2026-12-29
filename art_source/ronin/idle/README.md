# Idle ronin đã duyệt và tích hợp

Người dùng duyệt ngày 30/12/2026: **“Duyệt, ghép idle này vào game”**.

- 8 vòng idle, mỗi vòng 6 frame, 88 tick ở 60 Hz (1,467 giây).
- `ronin-idle.aseprite`: 48 vị trí timeline, 8 tag; nguồn chỉnh sửa bổ sung cho `../motion/ronin-motion.aseprite`.
- `registered/`: canvas 162×120, anchor (77,104), palette và alpha nhị phân.
- `agy-*/`: 8 tranh nguồn và receipt. Route `local:antigravity-cli`, model `agy-image_gen`, agent `gemini-helium-xhigh`, effort `xhigh`.
- `ask-*/`: prompt và guide; `idle-*/`: kết quả read thô. Chân dưới y=77 được lấy nguyên từ stand đã duyệt để giữ điểm tiếp đất.
- Runtime `assets/characters/ronin/motion/ronin.tres` ghép tám clip từ `assets/characters/ronin/idle/idle.tres`; 80 clip còn lại không đổi.

Cảnh báo raw về chân xa bị che trong hai góc profile đã được xử lý bằng pixel đứng đã duyệt. Clip builder vẫn báo `near_duplicate_holds`: value 2, threshold 0; loop seam value 0,894267 không có threshold và cần xem bằng mắt. Chi tiết giữ trong `QA_WARNINGS.json` và `built-clips/animation-clips.json`; không tuyên bố toàn bộ QC pass. Chuyển động thở nhẹ có chủ ý, không thêm rung toàn thân hoặc trượt chân.

Godot được kiểm tra import/khởi động cùng phần tích hợp; không chạy test tự động theo AGENTS.md.
