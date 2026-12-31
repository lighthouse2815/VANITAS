# Đô thị lớn có tường thành

**CHỜ NGƯỜI DÙNG DUYỆT** — theo yêu cầu dựng đô thị tương tự map Octopath II
đã xem, có tường thành bao quanh và camera/ánh sáng theo phong cách HD-2D.

Bản cục bộ nằm tại `art_source/proposals/walled-metropolis-v1/`, không thay
`scenes/city.tscn`, layout hoặc bộ asset runtime. Dùng lại bộ nhà Octopath,
collider, địa hình, nhân vật, camera, ánh sáng ngày/đêm và module tường lâu
đài có sẵn. Không thêm dependency hoặc nhạc.

- 50 công trình phố, ngoài nhà thờ và các công trình cảnh quan hiện có.
- 65 tuyến/đoạn đường: đại lộ, năm phố ngang, phố ven kênh, ngõ vào nhà,
  sân giếng và các tuyến sát thành. Hai cầu hiện có nối qua kênh.
- Vòng thành khoảng 80 × 119 m, bốn tháp góc và hai tháp cạnh cổng nam.
  Tường có collider; chân tường lấy cao độ địa hình, nền nhà dùng móng đá.
- Camera chơi dùng cấu hình khám phá mặc định đọc từ `KSPlayerCharacter`
  cục bộ: nghiêng 16,016°, FOV ngang 39,996°, khung 16:9, không có zoom.
  Offset gồm CineCamera và SpringArm; vẫn bám nhân vật với nội suy đang có.
  Đây là thông số mặc định Blueprint, chưa phải mọi override từng map.
  Ánh sáng mặc định 16 giờ: nắng ấm, bóng mềm, hậu cảnh
  mờ; dùng hậu kỳ HD-2D và đèn phố/cửa sổ ban đêm hiện có.
  Đây là cách dựng tương ứng trong Godot, chưa khớp từng pixel/shader Unreal.

## Dựng và mở

Chọn tên proposal mới nếu thư mục đã có. Ví dụ với bản đang chuẩn bị:

```bash
python3 tools/prepare_walled_city.py art_source/proposals/walled-metropolis-v1
godot --headless --path . --script tools/build_town_streets.gd -- \
  res://art_source/proposals/walled-metropolis-v1/layout.json
python3 tools/build_city_scene.py --proposal art_source/proposals/walled-metropolis-v1
./tools/run_game.sh res://art_source/proposals/walled-metropolis-v1/city.tscn
```

`prepare_walled_city.py` chỉ khởi tạo thư mục mới. Hai builder dựng lại đầu
ra của bản đang làm. Chạy generator không có `--proposal` vẫn dùng layout và
đường dẫn runtime hiện tại. `city_forest.gd` cho phép scene chỉ định danh sách
cây riêng; mặc định giữ `assets/data/city_forest.json`.

Đi bộ bằng WASD, Shift chạy, Space nhảy, Ctrl lăn, N đổi
buổi, P dừng giờ, R về quảng trường, Esc đóng. Không có phím V đổi style. Cửa vào đền
được tắt trong proposal để tránh quay lại map runtime khi đi xem.

Ảnh trong proposal: `overview.png`, `gate.png`, `street.png`, `night.png`.
Ảnh phố dùng camera chơi và hậu kỳ; ảnh tổng quan dùng camera riêng, tắt
sương để thấy vòng thành. Công cụ chụp cục bộ nằm trong `capture.gd`.

## Kiểm tra và giới hạn

Đã kiểm tra cú pháp Python/GDScript, Godot editor import và render ngày/đêm
trên Compatibility/NVIDIA. Đường được chia lưới theo cả chiều dài và chiều
rộng để không xuyên vào mặt đất ở các đoạn địa hình cong.
Không chạy hoặc thêm test tự động theo hướng dẫn dự án.

Nhà vẫn là cảnh quan đóng, chưa có nội thất, mua bán hoặc NPC mới. Tháp canh
chưa có cầu thang/lối đi trên thành. Chưa rà mọi mép va chạm, mọi ngõ hoặc
đo FPS trên nhiều thiết bị. Bộ scene/ảnh proposal chưa commit hoặc tích hợp
runtime trước khi người dùng duyệt rõ ràng trong chat.
