# Style thành phố VANITAS đã duyệt

Người dùng duyệt concept bằng “ok nhìn cũng ổn” và yêu cầu thấy thay đổi
trong game. `approved-concept.png` giữ hướng phối màu, vật liệu và kiến trúc;
đây là ảnh concept, không phải ảnh runtime.

Bản dựng thật tiếp tục dùng Godot Compatibility và Blender đã có:

- `tools/build_city.py`: model nhà, nhà thờ, cây, đài phun, quầy chợ, đèn và bồn hoa.
- `tools/build_city_scene.py`: sân nâng có ramp va chạm, lan can, cầu, cây và bố cục.
- `assets/materials/city_paving.png`: đá lát lớn, màu kem, mạch nhỏ và chi tiết vừa phải.
- `assets/materials/city_limestone.png`: đá tường theo hàng, cùng bảng màu với lát sân.
- `scripts/city_lighting.gd`: nắng ấm, bóng xanh xám còn chi tiết và đèn/cửa sổ ban đêm.

Hai ảnh vật liệu được tạo bằng imagegen tích hợp để triển khai hướng style
đã duyệt; prompt đầy đủ nằm trong `MATERIAL_PROMPTS.md`. Không trích ảnh từ
game tham khảo làm texture và không thêm dependency.

Dựng lại bằng các lệnh của dự án:

```bash
blender --background --factory-startup --python-exit-code 1 --python tools/build_city.py
python3 tools/build_city_scene.py
godot --headless --editor --path . --import
```

Giữ tên các vật liệu dùng chung để import áp lại đúng vật liệu Godot.
Va chạm giữ đơn giản; các bậc thang hiển thị dùng một ramp lồi để đi lên sân.
