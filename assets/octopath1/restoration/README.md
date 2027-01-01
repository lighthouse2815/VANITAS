# Thị trấn rừng và đấu trường

Mở từng scene bằng F6 trong Godot. Mỗi scene nạp dữ liệu khi chạy, không đổi
cảnh khởi động và không tạo va chạm hoặc logic gameplay.

| Scene | Mô hình đặt trong cảnh | Sprite động | Đèn | Component tĩnh bỏ qua |
| --- | ---: | ---: | ---: | ---: |
| T_Forest_L_A.tscn | 1.258 | 11 | 5 | 20 |
| T_Forest_L_B.tscn | 523 | 4 | 12 | 13 |
| T_Forest_L_C.tscn | 45 | 52 | 9 | 5 |
| water.tscn | 9 mẫu nước | | | |

- WASD di chuyển, Q/E xoay, cuộn chuột để đổi khoảng cách, Esc thoát.
- Đánh dấu thuộc tính Night ở node gốc hoặc chạy với `-- --night`.
- Thêm `-- --capture` để lưu ảnh vào `user://ot1_<khu>.png` rồi thoát.

Dữ liệu lấy từ các sublevel riêng trong Level/Area/Forest. Tệp map.json
giữ vị trí, quan hệ cha con và tham chiếu tài nguyên. Mỗi report.json
ghi nhận các trường hợp bỏ qua khi đọc dữ liệu Unreal. Sau bước đó, mặt
vách dùng thêm phép chiếu triplanar với texture màu từ glTF.

Bản dựng dùng lớp màu chính, không có đủ trọng số pha địa hình, vật liệu
động, cây rải tự động hay construction script. Rìa sublevel có thể lộ
khoảng trống. Sprite dùng clip và tốc độ nguồn. Ánh sáng ngày đêm,
cường độ đèn, gió, tốc độ nước và khúc xạ màn hình là các điều chỉnh Godot.
Không dùng các scene xem trước này làm màn chơi trực tiếp.
