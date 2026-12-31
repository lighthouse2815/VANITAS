# Xem riêng map Octopath II cục bộ

Viewer đọc bố cục từ `.umap` không mã hóa đã giải nén bằng công cụ hiện có,
dùng UAssetAPI trong `tools/octopath_metadata` và glTF tại `assets/octopath/`.
Không chạy game Octopath, không thay scene khởi động hoặc map VANITAS.

Chuẩn bị một proposal mới (không ghi đè thư mục đã tồn tại):

```bash
python3 tools/prepare_octopath_map.py \
  ~/.cache/vanitas-octopath-tools/unpacked/Octopath_Traveler2/Content/Level/Level/City/Twn_Cty_1_1_A.umap \
  --export-dir ~/.cache/vanitas-octopath-tools/export \
  --output art_source/proposals/octopath-original-city-view-v3
```

Bản xem đã chuẩn bị trên máy mở bằng:

```bash
./tools/run_game.sh --script tools/view_octopath_map.gd -- \
  res://art_source/proposals/octopath-original-city-view-v3/map.json
```

- Giữ chuột phải và rê: nhìn quanh.
- WASD: di chuyển camera; Q/E: xuống/lên; Shift: nhanh hơn.
- Cuộn chuột: điều chỉnh tốc độ.
- F: đổi giữa tổng quan và vị trí player start trong map, khi có dữ liệu.
- R: trở lại tổng quan; Esc: đóng viewer.

Thêm đường dẫn PNG tuyệt đối sau `map.json` để chụp bản xem rồi tự đóng.
Proposal có `map.json`, `report.json`, `REVIEW.md` và ảnh `preview.png` khi đã
chụp. Dữ liệu và hình chờ người dùng duyệt, không commit hoặc đưa vào runtime.

## Phạm vi đã đọc

Map `City/Twn_Cty_1_1_A` hiện tải được 2.157 static mesh component. Viewer đổi
trục Y/Z và centimet sang mét theo `UEViewer/Exporters/ExportGLTF.cpp`, giữ
chuỗi `AttachParent`, vị trí, rotator và tỉ lệ component trong map. Material
override được nối theo material slot của glTF đã xuất và texture nguồn.
Nền dùng lớp màu chính với triplanar Godot 0,25/m; đây là cách hiển thị gần
đúng, chưa chuyển blend, POM hoặc tham số UV của shader gốc. Ánh sáng viewer
là ánh sáng trung tính riêng để xem hình học.

Đây là bản xem một sublevel, chưa có gameplay hoặc va chạm. Chưa chuyển
blueprint template, landscape, foliage instance, spline mesh, NPC, particle,
nước, ánh sáng và các sublevel liên kết. Các component không có glTF hoặc
chỉ kế thừa mesh từ blueprint được ghi trong `report.json`. Viewer ẩn các bề
mặt còn dùng texture dummy/placeholder và báo số lượng trên màn hình, thay
vì hiện màu kiểm tra như cảnh hoàn chỉnh. Khoảng trống có thể là dữ liệu
thuộc nhóm chưa hỗ trợ. Không xem bản này là bản phục dựng đầy đủ game gốc.

## Đọc mesh kế thừa và đi bộ trong bố cục gốc

Importer có thêm `--content-dir` trỏ tới thư mục `Content/` đã giải nén cục
bộ. Nó theo `TemplateIndex` tới đúng export Blueprint, tiếp tục theo các
lớp template cha, rồi áp property của instance lên default. Mỗi reference
mesh/material được đọc trong import table của package sở hữu property;
không đoán tên mesh từ tên component. Transform kế thừa được giữ trong
manifest; `AttachParent` chỉ lấy từ instance map để tránh nhầm chỉ số export
của Blueprint sang chỉ số map. Trường hợp parent chỉ có trong template chưa
được nối lại tự động. Override material được gộp theo slot; slot None giữ
vật liệu của template trước đó.

Helper .NET được build một lần; đường dẫn DLL lấy bằng MSBuild, sau đó mỗi
package chỉ giải mã một lần trong lượt chuẩn bị. Không thêm dependency.
Template thiếu/không duy nhất được báo trong `unresolved_templates`; component
construction script thiếu mesh tường minh, sky sphere và mặt phẳng FX cần
shader Unreal được bỏ qua và ghi lý do, tránh làm sai hình ảnh/bounds.

Ví dụ dựng bản duyệt mới (thư mục output phải chưa tồn tại):

```bash
python3 tools/prepare_octopath_map.py \
  ~/.cache/vanitas-octopath-tools/unpacked/Octopath_Traveler2/Content/Level/Level/City/Twn_Cty_1_1_A.umap \
  --export-dir ~/.cache/vanitas-octopath-tools/export \
  --content-dir ~/.cache/vanitas-octopath-tools/unpacked/Octopath_Traveler2/Content \
  --output art_source/proposals/octopath-original-city-view-v6
```

Viewer có hai chế độ tùy chọn sau `--`:

```bash
# Xem bằng camera khám phá Blueprint: 16:9, FOV/pitch cố định, đúng trục UE +X.
./tools/run_game.sh --script tools/view_octopath_map.gd -- \
  res://art_source/proposals/octopath-original-city-view-v6/map.json --reference-camera

# Đi bộ trong bố cục gốc bằng nhân vật và điều khiển VANITAS hiện có.
./tools/run_game.sh --script tools/view_octopath_map.gd -- \
  res://art_source/proposals/octopath-original-city-view-v6/map.json --walk
```

Camera nguồn dùng các hằng số đã có trong `game_camera.gd`, đổi hướng nhìn
sang trục map UE thay vì hướng đường VANITAS. Đây vẫn là default Blueprint,
chưa có các camera lock/override theo vùng. `--reference-camera` cho dời góc
xem với WASD/Q/E nhưng giữ góc và FOV. `--walk` giữ camera bám nhân vật,
WASD đi, Shift chạy, Space nhảy, Ctrl lăn, R về điểm đầu, Esc thoát.

Chế độ đi bộ dùng `Mesh.create_trimesh_shape()` của Godot, tái sử dụng shape
theo mesh. Bỏ va chạm trên mesh có bề mặt bị ẩn vì shader chưa đọc được.
Dùng player start gốc, tìm mặt sàn ngay dưới nó; thiếu spawn hoặc sàn thì
dừng với lỗi thay vì dựng sàn/vị trí giả. Đây là **va chạm xấp xỉ từ hình
học hiển thị**, chưa chuyển collision hull/profile, cầu thang, navigation
hoặc gameplay của Unreal. Lá cây/hàng rào alpha và các ngõ có thể va chạm
khác nguồn. Nhấn R nếu rơi vào phần địa hình/sublevel còn thiếu.

Giữ cách mở viewer tự do cũ khi không truyền flag. Có thể thêm đường dẫn
PNG tuyệt đối để chụp render rồi tự đóng, như viewer cũ. Đây là ảnh render
để duyệt; không phải test tự động. Các scene/manifest/ảnh mới vẫn ở proposal
**CHỜ NGƯỜI DÙNG DUYỆT**, chưa thay map runtime. Không coi bố cục gốc cộng
camera nguồn là đã giống 100%: ánh sáng trung tính của viewer, material,
DOF, landscape, foliage, FX, NPC và sublevel vẫn còn thiếu/chưa khớp.


Kết quả thực tế của bản v6: đọc 46 package template không có lỗi giải tham
chiếu, xuất 2.394 instance/379 model riêng, gồm 237 mesh kế thừa. Bỏ qua 71
component: 27 sky/FX, 14 construction script thiếu mesh tường minh, 14 chưa
giải được mesh và 16 thiếu glTF. Viewer vẫn ẩn 26 bề mặt thiếu shader.
Đã render tổng quan và chế độ đi bộ bằng Godot Compatibility/NVIDIA; xuất
PNG thành công. Player start gốc có sàn hiển thị thấp hơn khoảng 5 m; ray
tìm sàn bên dưới trong phạm vi 30 m, giữ nguyên tọa độ ngang. Đã tạo 378
shape mesh dùng chung; chưa rà toàn bộ va chạm hoặc các tuyến di chuyển.
Ánh sáng trung tính có thêm bóng đổ ở chế độ camera nguồn/đi bộ; chưa phải
ánh sáng gốc. Không thêm/chạy test tự động. Review agy ở chế độ plan trả
về phát hiện về template/FX nhưng hết hạn 150 giây trước khi kết thúc toàn
lượt; không coi đó là review hoàn chỉnh.
