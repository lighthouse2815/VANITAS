# Chuyển động ronin đã duyệt

Người dùng duyệt bộ ronin-motion-v1 ngày 30/12/2026 với phản hồi **“on day”**.
Bộ có 88 clip cho tám hướng: idle, walk, run, draw, armed_idle, sheath, attack, jump, dodge, hurt, death.

- `ronin-motion.aseprite`: 432 vị trí timeline, 88 tag.
- `complete-set/`: 376 frame nguồn RGBA, canvas 162×120, anchor (77,104).
- `index.html`, `review/`: bản xem và bảng đối chiếu.
- 97 ảnh vẽ nguồn, prompt và body/plan giữ nguyên đường dẫn theo `provenance.json`.
- `QA_WARNINGS.md`, `qa-report.json`: cảnh báo gốc, không coi duyệt thẩm mỹ là xóa cảnh báo kỹ thuật.
- Runtime: `assets/characters/ronin/motion/ronin.tres` và 336 PNG được các clip tham chiếu.

Idle một frame trong bộ gốc đã được thay bằng tám vòng thở sáu frame từ `art_source/ronin/idle/`, được duyệt tiếp ngày 30/12/2026. `ronin.tres` runtime giữ đủ 88 tên clip; tám idle tham chiếu texture trong `assets/characters/ronin/idle/`. File Aseprite ở đây giữ bộ gốc; nguồn idle mới có file Aseprite riêng.

Nguồn được vẽ bằng imagegen tích hợp; không có model ID/chi phí trả về. Aseprite và Sprite Forge được dùng để xử lý/đóng gói. Bộ nguồn này là bản lưu đã duyệt; proposal gốc vẫn được giữ riêng.
