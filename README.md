# VANITAS

Bản chơi thử game 2.5D góc nhìn chéo từ trên xuống. Dùng Godot Standard
4.7.2 và GDScript, không cần .NET SDK hay thư viện bên ngoài.

## Chạy game

Từ thư mục dự án:

```bash
godot --path .
```

- **WASD / phím mũi tên:** di chuyển theo hướng trên màn hình.
- **R:** đưa nhân vật về điểm xuất phát.
- **Esc:** thoát game.

Phòng có sàn, tường, cột và các khối có va chạm. Camera trực giao giữ góc
nhìn cố định; nhân vật xoay theo hướng di chuyển. Bản này tập trung vào
di chuyển và không gian, chưa có chiến đấu hoặc lưu tiến trình.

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
- `scripts/player.gd`: di chuyển theo camera, trọng lực và quay nhân vật.
- `scripts/main.gd`: đặt lại nhân vật và thoát game.
- `tests/smoke_test.gd`: kiểm tra di chuyển, va chạm và thao tác đặt lại.

Giữ các file `.uid` trong Git; thư mục cache `.godot/` được bỏ qua.
