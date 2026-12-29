# VANITAS

Bản chơi thử game 2.5D dark fantasy, nhân vật pixel trong phòng đền 3D.
Dùng Godot Standard
4.7.2 và GDScript, không cần .NET SDK hay thư viện bên ngoài.

## Chạy game

Từ thư mục dự án:

```bash
godot --path .
```

- **WASD / phím mũi tên:** di chuyển theo hướng trên màn hình.
- **E:** khơi lại đài lửa khi đứng gần; đốm lửa nâng lên và vùng sáng mở rộng.
- **R:** đưa nhân vật về điểm xuất phát.
- **Esc:** thoát game.

Lối vào nối liền với đại sảnh, có sàn đá, trụ cổng, cửa vòm, mộ đá và chậu lửa
có va chạm. Camera phối cảnh bám mượt theo nhân vật, giữ góc nhìn theo trục
phòng và giới hạn vị trí ở gần các biên. Nhân vật có animation đi bộ và đứng yên bốn
hướng; sprite luôn hướng về camera và vẫn bị vật thể 3D che khuất.
Sàn phiến đá, tường gạch và cột đá chạm dùng vật liệu khác nhau. Ngọn lửa
có lõi sáng và đầu ngọn dao động trên nền ánh sáng xanh lạnh. Bản này tập trung vào
di chuyển, không gian và tương tác đài lửa, chưa có chiến đấu hoặc lưu tiến trình.
Trạng thái đài lửa được giữ trong phiên chơi; phím R chỉ đưa nhân vật về điểm đầu.

## Làm việc qua CLI

Import tài nguyên và kiểm tra script mà không mở editor:

```bash
godot --headless --editor --path . --import
```

Chạy kiểm tra tự động:

```bash
godot --headless --path . --fixed-fps 60 --script res://tests/smoke_test.gd
```

Chạy màn chính không giao diện rồi tự thoát sau 120 frame:

```bash
godot --headless --path . --quit-after 120
```

Để xem hình ảnh và chơi thử, chạy game bình thường bằng lệnh đầu tiên.
Chỉ cần export template khi đóng gói game.

## Cấu trúc

- `scenes/main.tscn`: căn phòng, camera, ánh sáng và giao diện.
- `scenes/player.tscn`: hình dáng và va chạm của nhân vật.
- `scenes/column.tscn`, `scenes/brazier.tscn`: cột và chậu lửa dùng lại trong phòng.
- `scenes/archway.tscn`: khung cửa vòm của hậu điện.
- `assets/characters/`: sprite sheet và animation nhân vật.
- `assets/materials/`: texture đá và vật liệu dùng chung.
- `assets/ART.md`: nguồn asset và prompt tạo hình ảnh.
- `docs/STYLE_GUIDE.md`: quan sát từ video Ash of Light và hướng chỉnh hình ảnh.
- `scripts/player.gd`: di chuyển theo camera, trọng lực và chọn animation.
- `scripts/main.gd`: camera, tương tác đài lửa, đặt lại nhân vật và thoát game.
- `tests/smoke_test.gd`: kiểm tra di chuyển, animation, camera, va chạm và thao tác đặt lại.

Giữ các file `.uid` trong Git; thư mục cache `.godot/` được bỏ qua.
