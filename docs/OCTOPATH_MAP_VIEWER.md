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
