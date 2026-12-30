# 110 mô hình được xử lý bổ sung

Đây là hình học gốc từ các file game cục bộ đã cung cấp. Không thay đổi mesh,
UV hay buffer đỉnh. Material debug do UE Viewer tự gán đã được loại bỏ.

| Trạng thái trong manifest | Số mẫu | Cách dùng |
| --- | ---: | --- |
| `textured` | 27 | Có texture màu cơ bản cho toàn bộ slot được mesh sử dụng |
| `partial_materials` | 38 | Giữ các material có dữ liệu xác định; cần gán thêm vào slot còn thiếu |
| `geometry_only` | 45 | Có mesh/UV; chưa có material nguồn đủ dữ liệu để biểu diễn |

Tổng 110/110 file đã được Godot import, tải và instantiate thành công;
kết quả nằm ở `../model-recovery-import-check.json`. Đây là kiểm tra khả năng
đọc tài nguyên, không phải xác nhận shader giống hoàn toàn game gốc.

Kéo file `.gltf` vào scene để dùng. Khi chưa có material, Godot hiển thị màu
mặc định của engine; màu này không phải màu được khôi phục từ game. Các mesh
FX như vệt chém, vòng, mặt phẳng hay mesh nước cần material/particle behavior
do người dùng gán tiếp, chưa có hiệu ứng chỉ bằng cách kéo vào scene.

## Dữ liệu đã khôi phục

- Đọc texture từ cả material cha và con, ưu tiên override có tên rõ ràng;
  override `None` không được thay bằng texture cũ của cha.
- Giữ đúng đường dẫn tham chiếu, không chọn ngẫu nhiên giữa các texture trùng
  tên. Chỉ dùng `BaseTexture` khi không cần mask riêng đang bật.
- Với ground có hai lớp màu giống nhau, giữ texture đó trên UV xuất sẵn.
  Các ground có hai lớp khác nhau vẫn chờ dữ liệu blend, không tự chọn một lớp.
- Giữ alpha mode, ngưỡng mask và culling từ material gốc. PBR cơ bản tiếp tục
  dùng metallic 0 và roughness 0.85 như thư viện trước.

Material Z-planar, dissolve, dithering, UV tiling của particle, normal,
emissive, refraction và shader theo thời gian chưa được tái dựng. `textured`
chỉ xác nhận đủ tham chiếu màu cơ bản; không xác nhận các hiệu ứng này.
Kính chỉ có cubemap, shader nước thiếu albedo và các material hằng không đủ
thông tin nguồn vẫn được ghi rõ ở `missing_materials`.

## Xem và đối soát

- `manifest.json`: đủ 110 mẫu, số material đã nối, từng slot còn thiếu và giới hạn.
- `source-material-references.json`: tham chiếu material đọc bằng UAssetAPI.
- `source-check.json`: đối chiếu nodes, accessor và buffer với nguồn; 110/110
  mô hình giữ nguyên hình học, không có chênh lệch.
- Trong mỗi glTF, `extras` giữ nguồn, trạng thái và giới hạn của chính mẫu đó.
- `scenes/octopath_recovered_models_gallery.tscn`: xem toàn bộ; số 001–110
  theo thứ tự manifest. Nhãn xanh là đủ texture cơ bản, vàng là thiếu một phần,
  trắng là chỉ có mesh. Các mẫu chỉ được thu/phóng và sắp xếp trong scene xem,
  kích thước asset gốc không đổi.
- Ảnh chụp Godot:
  `art_source/proposals/octopath-model-recovery-v1/preview.png`.

Không có mô hình nào trong nhóm này được đặt thêm vào map đang chơi.
