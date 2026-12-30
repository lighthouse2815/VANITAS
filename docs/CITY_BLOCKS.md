# Thành phố theo ô phố và mạng đường

ĐÃ TÍCH HỢP theo yêu cầu tiếp tục thiết kế thành phố có nhà cửa và đường đi.
Bố cục mới lưu ở `assets/data/city_blocks.json`, dùng chung cho generator,
mesh đường và việc lọc cây. Tiếp tục dùng bộ asset Octopath đã chuẩn hóa.

Bản phát triển mới thêm cửa hiệu, bàn ghế và sân tháp đồng hồ:
[CITY_LIFE.md](CITY_LIFE.md). Các số liệu dưới đây mô tả lượt ô phố ban đầu.

## Bố cục

- 21 công trình: năm nhà/cửa hàng/hội quán quanh chợ-vườn, hai dãy mỗi dãy
  sáu nhà phía nam kênh và bốn nhà trên sườn đồi quay mặt về phố phía bắc.
- Phố chính nối cầu trung tâm qua khu dân cư lên đồi. Đường ngang ven kênh,
  hai đường ngang khu nhà và các ngõ bên tạo mạng ô phố; có lối nhỏ từ vỉa hè
  tới từng mặt tiền, không để nhà đứng rời trên cỏ.
- 29 đoạn/tuyến trong dữ liệu, gồm đường chính, ngõ, sân chợ/vườn và đường
  vào nhà. Mặt đường đá cuội, vỉa hè phiến đá rộng khoảng 1,1 m mỗi bên.
- Thêm hoa trước cửa, ghế dọc phố và đèn ở giao lộ. Giữ quảng trường, chợ,
  vườn, cầu qua kênh và tuyến lên nhà thờ. Nhà vẫn là cảnh quan đóng, chưa
  có nội thất hoặc mua bán.

## Đường bám địa hình và va chạm

`tools/build_town_streets.gd` dùng SurfaceTool có sẵn của Godot, chia mặt
đường theo bước tối đa 0,75 m và lấy cao độ từ lưới địa hình đã có. Đường
không bị chìm vào đồi như các tấm sàn phẳng trước đây. UV theo vị trí thế
giới để các đoạn giao nhau cùng mật độ texture. `streets.tscn` giữ mesh
và tham chiếu material; runtime không đọc thư mục proposal hoặc source grid.
Địa hình có sẵn tiếp tục làm collider đi bộ, mặt đường là lớp trang trí
cao hơn vài centimet để tránh tạo bậc chắn hoặc collider chồng nhau.

Generator lọc cây theo footprint nhà và khoảng cách tới đường, lấy danh
sách gốc từ metadata địa hình nên việc đổi bố cục không làm mất dữ liệu gốc.
128 cây còn lại được `city_forest.gd` dựng cả hình và collider từ cùng JSON.
Collider cây cache cũ được bỏ khi tải scene; import địa hình mới không còn
bake collider cây từ JSON. Tránh trường hợp cây đã biến mất nhưng collider
cũ vẫn chặn đường sau khi đổi layout.

## Dựng lại

1. Chép `assets/data/city_blocks.json` thành `layout.json` trong proposal mới.
2. Chạy `godot --headless --path . --script tools/build_town_streets.gd -- res://art_source/proposals/NEW_NAME/layout.json`.
3. Đưa `streets.tscn` đã xem vào `assets/models/octopath_town/streets.tscn`.
4. Chạy `python3 tools/build_city_scene.py` rồi import Godot như trước.

Khi đổi đường cần dựng lại cả streets.tscn lẫn city.tscn để mặt đường và
việc lọc cây dùng cùng layout. Không thay GLB đang có sửa riêng của người dùng.

## Kiểm tra và ảnh

Đã kiểm tra cú pháp Python/GDScript, import Godot không lỗi, chạy render
camera chơi ở quảng trường/chợ/vườn/khu nhà và chụp toàn cảnh. Runtime xác
nhận 128 collider thân cây, trùng danh sách 128 cây hiển thị. Không chạy bộ
test tự động; chưa đi rà mọi ngõ bằng chạy/lăn/nhảy hoặc đo FPS nhiều thiết bị.

- [Toàn cảnh](screenshots/octopath-city-blocks/overview.png).
- [Phố dân cư](screenshots/octopath-city-blocks/residential.png).
- [Quảng trường](screenshots/octopath-city-blocks/plaza.png).
- [Chợ](screenshots/octopath-city-blocks/market.png).
- [Vườn](screenshots/octopath-city-blocks/garden.png).
- [Đêm](screenshots/octopath-city-blocks/night.png).

- [Phố dân cư ban đêm](screenshots/octopath-city-blocks/residential-night.png).
