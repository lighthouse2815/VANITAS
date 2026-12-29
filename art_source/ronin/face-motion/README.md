# Ronin — cập nhật mặt trên 88 clip tám hướng

Người dùng duyệt mẫu pixel bên phải trong `ronin-face-v1` bằng **“ok”** và
yêu cầu tiếp tục **“lam di”**, ngày 30/12/2026. Bản này áp dụng mẫu mặt đó
cho bộ chuyển động đã duyệt, giữ hình cơ thể và động tác hiện có.

- 88 clip, tám hướng, 384 PNG được tham chiếu; idle sáu frame mỗi hướng.
- Canvas 260×192, chiều cao tham chiếu 128 px, gốc chân
  (123.5802469136, 166.4), pixel size 0.01255. Chiều cao thế giới vẫn 1.6064 m.
- Imagegen vẽ lại bốn bảng mặt theo mẫu đã duyệt. Vùng mặt được ghép vào
  235 frame; những frame quay lưng, bị tóc che và một vùng mặt không có thay
  đổi được giữ nguyên sau resize. Không vẽ mới toàn thân: cơ thể được tăng
  từ canvas 162×120 bằng nearest, alpha và pixel ngoài mask mặt giữ nguyên.
- Mặt được tái sử dụng trong idle/đi/chạy để ổn định ngũ quan. Góc SW dùng
  vùng mặt SE lật ngang, ghép vào tư thế SW; không lật tóc, trang phục, giáp
  hoặc kiếm. Chi tiết chuyển nguồn từng frame có trong `face-changes.json`.
- `ronin-face-motion.aseprite`: nguồn chỉnh sửa đủ 88 tag, 472 vị trí timeline.
- `frames/`, `clips.json`: ảnh và timing nguồn; `built-clips/`: clip, preview
  và QA do Sprite Forge đóng gói; `index.html`: bản so sánh cùng nhịp, cùng
  chiều cao hiển thị, có chọn hướng/động tác và xem từng frame.
- `generation/`: bốn guide, prompt, tranh nguồn và receipt đã bỏ metadata
  tài khoản. Route `antigravity-cli`, công cụ `agy-image_gen`, agent
  `gemini-helium-xhigh`, effort `xhigh`; quota thuê bao, receipt ghi 0 USD/lượt.

Imagegen trả bốn ảnh 1248×832 từ yêu cầu 1536×1024. Sáu lượt còn lại bị
`RESOURCE_EXHAUSTED` / HTTP 429; không đổi model hay provider để gọi tiếp.
Các vùng mặt đã sinh được đăng ký lại trên lưới và dùng chung theo hướng/
tư thế. Vì vậy đây là cập nhật mặt dựa trên ảnh đã sinh, không phải 384 ảnh
được model vẽ riêng. Ảnh gốc và proposal trung gian vẫn được giữ.

## Kiểm tra và giới hạn

Sprite Forge xác nhận 384 PNG giữ byte khi đóng gói, 88 timeline preview
đọc lại được; exporter Godot Sprite3D round-trip pass. Đã đối chiếu alpha
và pixel ngoài vùng mặt với nguồn resize, đọc lại file Aseprite và kiểm tra
Godot import/khởi động thành phố, đền cùng hình trong game. Không chạy test
tự động gameplay theo AGENTS.md.

QA vẫn có `near_duplicate_holds`: **value 3, threshold 0** trong
`built-clips/animation-clips.json`:

- `idle_ne`, vị trí 0–1: `frames/frame-180.png`, `frames/frame-181.png`,
  MAE 1.3741, threshold 1.5, tổng 500 ms.
- `idle_ne`, vị trí 2–3: `frames/frame-182.png`, `frames/frame-183.png`,
  MAE 1.2861, threshold 1.5, tổng 500 ms.
- `idle_s`, vị trí 3–4: `frames/frame-195.png`, `frames/frame-196.png`,
  MAE 1.0694, threshold 1.5, tổng 500 ms.

`loop_seam`: **value 1.285058, threshold null**, trạng thái
`needs-visual-review`. Idle thở nhẹ nên các frame gần giống nhau được giữ;
không xóa frame hoặc đổi chuyển động chỉ để loại cảnh báo. Các cảnh báo
chuyển động cơ thể gốc vẫn ở `../motion/QA_WARNINGS.md` và
`../idle/QA_WARNINGS.json`; không tuyên bố toàn bộ QC pass.

Ở camera xa, mặt vẫn chỉ chiếm ít pixel; con lăn zoom gần để thấy biểu cảm.
Cận mặt phóng lớn trong preview là hình kiểm tra, không phải độ rõ ở mọi
khoảng cách trong game.
