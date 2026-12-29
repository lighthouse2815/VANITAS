# Idle động ronin

**ĐÃ DUYỆT ngày 30/12/2026** — “Duyệt, ghép idle này vào game”

Đã vẽ 6 frame mỗi hướng, đủ 8 hướng; vòng thở 88 tick/60 Hz (1,467 giây).
Bản xem HTML trước đây đã được xóa; ảnh và dữ liệu gốc vẫn giữ trong thư mục.

Route: `local:antigravity-cli`, image model `agy-image_gen`, agent `gemini-helium-xhigh`, effort `xhigh`; receipt trong `agy-*/job.json`. Imagegen tích hợp trả 401 token_revoked, tuyến local của Sprite Forge đã vẽ thành công.

Head và palette được giữ theo stand đã duyệt. Chân, phần dưới hông và đuôi vỏ kiếm từ 27 px trên mặt đất trở xuống dùng nguyên pixel đứng cũ để cố định chân; không vẽ thủ công. Một số tranh profile che chân xa nên raw read có cảnh báo missing foot; phần dưới được phục hồi từ sprite đã duyệt trong `registered/`.

Đã đưa vào runtime sau khi người dùng duyệt. Không chạy test tự động.
