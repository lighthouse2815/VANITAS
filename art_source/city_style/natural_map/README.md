# Nguồn địa hình tự nhiên

Người dùng yêu cầu triển khai núi/vách đá, hoàn thiện rìa map và xác nhận
“ko can duyet” ngày 30/12/2026: cho phép tích hợp trực tiếp bộ mới.
Proposal gốc cục bộ ở `art_source/proposals/city-natural-map-v1/` được giữ
nguyên làm lịch sử; runtime không phụ thuộc thư mục proposal.

- Nguồn: `art_source/natural_city_terrain.blend`.
- Generator Blender: `tools/build_natural_city.py`.
- Model: `assets/models/city/natural_city_terrain.glb`.
- Cao độ/bố cục cây: `art_source/natural_city_geometry.json`.
- Cây runtime: `assets/data/city_forest.json`, ghép bằng `scripts/city_forest.gd`.
- Vật liệu runtime: `assets/materials/natural_map/`.
- Shader: `assets/shaders/natural_terrain.gdshader`, `natural_stream.gdshader`.

`cliff-grey.png` và `meadow.png` tạo bằng imagegen tích hợp, prompt lưu tại
đây. `dirt.png` dùng lại texture đất đã có trong proposal
`forest-stream-3d-v1/textures`. Cây lá rộng, cầu, nhà, ronin và shader thác
dùng lại project, không thêm dependency.

Địa hình rộng 300 × 300 m, bước lưới 0,625 m; 231.361 vertex, 460.800 tam
giác bề mặt, 143.092 tam giác va chạm mặt đất khô. Các mesh nước và đá lẻ
tách riêng. Đường mòn cong được lưu trong vertex color; triplanar trộn đá
theo độ dốc. 150 cây theo vị trí cố định, tránh đường, suối và dốc gắt.

```bash
blender --background --factory-startup --python-exit-code 1 --python tools/build_natural_city.py
godot --headless --editor --path . --import
```

`scripts/import_natural_terrain.gd` gán vật liệu, tạo trimesh mặt đất/đá,
ẩn mesh collider và tạo collider thân cây. Khi vào thành phố, SurfaceTool
gộp các phần của cây theo vật liệu; MultiMesh chia rừng theo ô 24 m để Godot
bỏ qua cụm nằm ngoài góc nhìn. Buffer cây tạo với renderer đang chạy để
không bị mất sau import headless.
Model vẫn có các mesh riêng để chỉnh trong Blender. Không sửa raster bằng
script; ảnh minh họa là viewport Godot.
