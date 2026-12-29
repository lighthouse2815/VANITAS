# Mẫu mặt ronin đã duyệt

Người dùng duyệt mẫu bên phải trong `ronin-face-v1/index.html` bằng phản hồi **“ok”**, ngày 30/12/2026.

- `master/ronin.png`: mẫu pixel 78×128, làm tham chiếu cập nhật đầu/mặt đồng bộ các hướng và animation.
- `generation/`: tranh nguồn do imagegen chỉnh riêng mặt, prompt và provenance đã loại metadata tài khoản; `ask/` giữ ruler và thiết kế tham chiếu.
- `comparison.png`: so sánh với sprite cũ ở cùng chiều cao hiển thị (bản xem HTML đã xóa).
- Route `antigravity-cli`, model công cụ `agy-image_gen`, agent `gemini-helium-xhigh`, effort `xhigh`; dùng quota thuê bao, receipt ghi 0 USD/lần gọi.
- Đã xem sprite sau xử lý, alpha nhị phân, 48 màu; `master/ronin.json` không báo warning. Chi tiết mắt/tàn nhang vẫn nhỏ khi toàn thân hiển thị khoảng 100 px.

Đây là nguồn mẫu đã duyệt; commit nguồn này chưa thay bộ chuyển động runtime. Proposal ban đầu vẫn được giữ nguyên.
