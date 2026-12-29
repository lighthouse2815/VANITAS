# Bộ kiến trúc ven kênh đã duyệt

Người dùng duyệt hướng `hd2d-terraced-town-v1/concept-board.png` bằng “lam di”
trong cuộc chat chính sau khi xem bản concept. Bản sao `concept-board.png`
và `PROMPT_FULL.txt` lưu thiết kế đã duyệt; chúng là ảnh do imagegen tạo,
không phải screenshot runtime hoặc texture trích từ game tham khảo.

Triển khai theo skill `generate2dmap` của Agent Sprite Forge, revision
`76e432ef1901038731ef4404508fe63ab9468342`: giữ nhân vật pixel, lớp kiến trúc
có chiều sâu, vật liệu không chứa ánh nắng vẽ sẵn, mặt đất và chân nhân vật
rõ, ánh sáng ấm và bóng lạnh còn chi tiết. `hd2d_stage.py blender` đã xác
nhận Blender 5.3.1. Đầu ra vẫn là model thật cho project Godot hiện có.

- Nguồn biên tập: `art_source/city_terraced.blend`.
- Model: `assets/models/city/terraced/`, gồm nhà ven kênh, cầu vòm, cầu thang,
  đèn và đoạn lan can dùng lại.
- Vật liệu: `assets/materials/terraced/`, dùng StandardMaterial3D có sẵn,
  texture đá của dự án và triplanar để giữ tỷ lệ theo mét. `timber.png` được
  tạo bằng imagegen để triển khai phần gỗ trong hướng concept đã duyệt;
  `TIMBER_PROMPT.txt` lưu nguyên prompt. Không có nắng/bóng vẽ sẵn trong ảnh.
- Import: `scripts/import_architecture.gd` ánh xạ các tên `Terrace*`;
  kính đèn dùng vật liệu phát sáng điều khiển bởi đồng hồ ngày đêm.

```bash
blender --background --factory-startup --python-exit-code 1 --python tools/build_city.py -- --terraced-kit
python3 tools/build_city_scene.py
godot --headless --editor --path . --import
```

`--terraced-kit` chỉ xuất bộ mới, giữ nguyên model và nguồn Blender của bộ
thành phố cũ. Nguồn mới có từng scene riêng để tiếp tục chỉnh trong Blender.
Va chạm dùng shape đơn giản của Godot: cầu chia các dốc lồi bám độ cong,
cầu thang dùng ramp; không dùng collider tam giác của toàn bộ mesh.

Số tam giác thực tế sau xuất Blender: nhà 32.788, cầu 21.332, cầu thang
10.640, đèn 2.512 và lan can 2.668. Mỗi model được join thành một mesh với
các surface vật liệu; Godot tiếp tục tạo LOD khi import.

## Bản dựng trong Godot

- `runtime-day.png`: bộ nhà, cầu và lan can ở 16:00.
- `runtime-evening.png`: cùng góc máy ở 18:00, đèn và cửa sổ sáng theo đồng hồ.
- `runtime-stairs.png`: cầu thang mới và sân nhà thờ.

Ba ảnh được chụp trực tiếp từ viewport Godot ở 1280 × 800, giữ sprite runtime;
không dùng imagegen để chỉnh ảnh chụp. Đã xuất Blender, import Godot và xem
các góc này. Ảnh không xác nhận mọi tuyến di chuyển hoặc hiệu năng thiết bị.
Các model cũ ở ngoài bộ ven kênh vẫn dùng phong cách/vật liệu trước đó.

Camera thành phố nghiêng 35°, xoay 35° để thấy mặt bên kiến trúc. Bắt đầu
lúc 16:00; N đổi buổi, P dừng đồng hồ như trước. Nền xa được hạ dưới đáy
kênh để không che mặt nước; khoảng sương lùi ra sau vùng chơi chính.
