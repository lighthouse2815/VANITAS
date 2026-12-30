# Vật liệu Godot cho các mesh Octopath còn thiếu

Các công cụ này dựng vật liệu phù hợp Godot/VANITAS và scene bao ngoài,
không phục hồi nguyên graph shader Unreal. File glTF/BIN, material đã khôi
phục và báo cáo recovery nguồn được giữ nguyên.

## Chuẩn bị bản duyệt

Yêu cầu Python chuẩn, Godot hiện có và thư mục UE Viewer export cục bộ như
quy trình trong `assets/octopath/README.md`. Không thêm dependency.

```bash
python3 tools/prepare_octopath_materials.py EXPORT_DIRECTORY art_source/proposals/octopath-materials-v1
godot --headless --path . --script tools/build_octopath_materials.gd -- res://art_source/proposals/octopath-materials-v1/plan.json
godot --path . res://art_source/proposals/octopath-materials-v1/closeup.tscn
```

Chọn tên thư mục mới nếu đã có proposal; công cụ chuẩn bị không ghi đè
`plan.json` đang tồn tại. `gallery.tscn` xem cả bộ, `closeup.tscn` xem mẫu đại
diện. Các scene mẫu chỉ đổi tỷ lệ/vị trí/hướng trình bày, không đổi asset gốc.

## Phạm vi

Với bộ dữ liệu hiện tại: 45 model, 11 material, thuộc các nhóm nước (14), thác
(3), kính (14), gương (1), nền hai lớp (8), đá (4), lá có mask (1).

- Nước dùng shader `natural_stream` sẵn có, tắt fade mép UV cho mesh đạo cụ;
  kính/gương dùng `StandardMaterial3D`, đá và thác tái dùng material hiện có.
- Nền dùng hai texture nguồn với phép trộn và phép chiếu thế giới mới; đây
  là bản dựng cho Godot, không phải weight map gốc. Lá dùng albedo và mask
  nguồn, lấy kênh R của mask.
- Không thay source mesh, UV, actor, collision, map hoặc đồng hồ ngày đêm.
- Chỉ ghi đè surface đang thiếu material. Công cụ kiểm tra số surface,
  từ chối ghi đè material có sẵn và xác nhận override sau khi tải lại scene.
- Chỉ tắt bóng đổ khi toàn bộ surface của một mesh là nước/thác/kính;
  khung gỗ/đá của mesh nhiều material vẫn giữ bóng.
- Shader nước cũ giữ mặc định `fade_uv_edges=true`, `opacity=0.97`.
  Hai tham số mới không đổi cấu hình các material hiện tại của thành phố.

Không có khúc xạ, phản chiếu gương theo mặt phẳng hay hiệu ứng gameplay gốc.
Gương phản chiếu môi trường; mesh FX còn thiếu định nghĩa hiệu ứng không
được gán material phỏng đoán để tính là hoàn tất.

## Bàn giao và duyệt

`plan.json` lưu nguồn/nhóm vật liệu và những mẫu chưa xử lý. `build-report.json`
ghi 45 scene đã dựng và xác minh sau khi lưu/tải lại. Nguồn texture và tên
surface giữ trong bindings của từng model.

Đặt `REVIEW.md` ghi **CHỜ NGƯỜI DÙNG DUYỆT**, kèm ảnh PNG chụp Godot trong
proposal. Chỉ áp bộ material/scene này vào thư viện runtime sau khi được
duyệt trong chat chính theo `AGENTS.md`; không commit asset chờ duyệt.
