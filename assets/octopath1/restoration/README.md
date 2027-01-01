# Thị trấn rừng và đấu trường

Mở từng scene bằng F6 trong Godot. Mỗi scene nạp dữ liệu khi chạy, không đổi
cảnh khởi động và không tạo va chạm hoặc logic gameplay.

| Scene | Mô hình đặt trong cảnh | Sprite động | Đèn | Sương và tia sáng | Component tĩnh bỏ qua |
| --- | ---: | ---: | ---: | ---: | ---: |
| T_Forest_L_A.tscn | 1.258 | 11 | 5 | 12 | 8 |
| T_Forest_L_B.tscn | 523 | 4 | 12 | 9 | 4 |
| T_Forest_L_C.tscn | 45 | 52 | 9 | 4 | 1 |
| water.tscn | 9 mẫu nước | | | | |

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

## Hiệu ứng trên mesh

Mở `fx.tscn` bằng F6. Dùng ← và → để chuyển 7 trang, Esc để thoát.
Cờ `-- --capture` lưu từng trang vào `user://ot1_fx1.png` đến `ot1_fx7.png`.

`fx.json` chứa 85 cặp mesh và vật liệu theo tham chiếu từ 240 gói particle.
Trong 83 biến thể có thể xem, 73 dùng texture màu, 5 dùng mặt nạ làm độ sáng,
3 dùng khúc xạ màn hình và 2 hiển thị texture SubUV tĩnh. Hai tổ hợp dùng
FxMii_Box_A không có texture khả dụng và được đánh dấu unresolved.
Một số mẫu rất mờ khi đứng riêng hoặc khi nhìn nghiêng.

Hàm tĩnh `build_variant(entry)` trong `fx.gd` nhận một mục từ fx.json, trả về
Node3D theo kích thước nguồn hoặc null khi không có vật liệu. Gallery đổi tỉ lệ
để so sánh. Bản này chưa mô phỏng đầy đủ emitter, đường cong màu, thời gian
sống, chuyển khung SubUV hoặc chuyển động của hệ particle trong Unreal.

## Lớp sương và tia sáng

Ba khu dùng 19 BP_FogSheet và 6 BP_LightBeam. Shader Godot dùng texture noise,
mặt nạ và thông số vật liệu động từ từng component. Độ sáng đã điều chỉnh
cho hai chế độ ngày đêm. Trong 13 component còn bỏ qua có 7 trigger chuyển
khu bị ẩn và 6 component không có tham chiếu mesh xác định.

## Vật liệu thay thế

Mở `materials.tscn` bằng F6 rồi dùng ← và → để xem 131 mẫu trên 11 trang.
Các mẫu chỉ áp dụng trong thư viện này. Tệp `coverage.json` tra cứu theo
đường dẫn nguồn trong `recovered_models/manifest.json`.

- 116 mesh M_Delete được đối chiếu với tám sublevel. Cả 293 bề mặt đều
  tham chiếu M_Delete và không tìm thấy vật liệu thay thế tại component.
  Chế độ terrain_option dùng lớp màu sàn của cùng bản đồ, chiếu triplanar.
  Không tự bật các mặt này trong bản đồ vì chúng có thể cần được ẩn.
- 10 mảnh mái và vách dùng chung atlas River_MA với các mảnh đầu, cuối
  còn vật liệu trong bộ Com_A. Đây là lựa chọn suy ra, có thể lệch UV.
- Hai khối Black_NoFog dùng vật liệu đen không chịu sương. Ba mesh dùng
  màu cơ bản của CubeMaterial, Markermaterial hoặc BasicShapeMaterial,
  chưa có thay đổi màu theo ngữ cảnh gameplay.
