# Bộ sân nhà thờ HD-2D đã duyệt

Người dùng duyệt bộ proposal `cathedral-court-hd2d-v1` bằng yêu cầu
“tich hop luon di” ngày 30/12/2026.

- Model runtime: `assets/models/city/cathedral_court.glb`.
- Nguồn: `art_source/cathedral_court.blend`, dựng lại bằng
  `blender --background --factory-startup --python-exit-code 1 --python tools/build_cathedral_court.py`.
- Metadata hình học/đường lan can: `art_source/cathedral_court_geometry.json`;
  generator thành phố dùng metadata này để dựng collider.
- Texture runtime và material: `assets/materials/court/`.
- Hiệu ứng thác: `assets/shaders/court_waterfall.gdshader`.
- Ba texture lát được tạo bằng built-in imagegen, prompt nguyên văn lưu cạnh
  tài liệu này. Đá/cỏ dùng lại nguyên trạng từ proposal rừng đã có.
- Nghiên cứu tham khảo: `docs/REFERENCE_STUDY_2026-12-30.md`. Không trích
  texture/model từ ảnh hoặc game tham khảo.

Nguồn Blender chỉ chứa hình học; material runtime được gán qua
`scripts/import_architecture.gd`. Kích thước dùng mét; hệ trục Blender
Z-up được xuất GLB Y-up. Cao độ đặt trong scene thành phố, không bake vào mesh.
Ảnh và script preview cũ giữ ngoài Git; game không tham chiếu proposal.
