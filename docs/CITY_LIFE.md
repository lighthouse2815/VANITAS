# Cửa hiệu, vườn nghỉ và sân đồng hồ

ĐÃ TÍCH HỢP theo yêu cầu dùng nhiều asset mới để phát triển thành phố.
Bộ prefab tăng từ 15 lên 33 loại; cả 33 loại được dùng trong scene với
142 instance nhập từ thư viện Octopath. Giữ mạng ô phố, tuyến cầu/kênh,
đường lên nhà thờ và hệ di chuyển hiện có.

Bản phát triển tiếp theo: [phố ven kênh và sân giếng](OCTOPATH_STREET_COMPOSITION.md).
Các số liệu ở trang này mô tả lượt cửa hiệu/vườn ban đầu.

## Những phần bổ sung

- Ba biến thể nhà mái/ngõ và nhà buôn thay một số nhà lặp trong các ô phố;
  hướng mặt tiền được kiểm tra bằng ảnh Godot trước khi áp dụng.
- Biển nhà trọ, quán và cửa hiệu gắn ở độ cao mặt tiền; không có collider
  treo gây cản người chơi. Đây là biển trang trí, chưa có giao dịch/nội thất.
- Chợ có giỏ bánh mì, cá, nho, cam và rau riêng theo quầy thay vì lặp một
  loại hàng. Xe hàng thứ hai ở rìa khu nhà, không đặt giữa trục đường.
- Hai bàn gỗ và bốn ghế đẩu tạo khoảng nghỉ trong vườn, thêm giỏ và chậu hoa
  trắng/vàng xen hoa đỏ. Dịch một cây khỏi đường ngắm camera chơi.
- Tháp đồng hồ, giếng đá, ghế và tượng 3D tạo điểm nhấn tại sân phía nam;
  mở dài đại lộ, nối sân và vườn tượng bằng ba tuyến/đoạn lát mới.
- Đèn mặt tháp và sân dùng đồng hồ ngày/đêm. Đèn điểm nhấn có hệ số năng lượng
  riêng; các đèn cửa trước đó giữ mặc định. Tháp là cảnh quan, kim đồng hồ
  chưa được đồng bộ với WorldClock.

Khu vực có 21 nhà/công trình phố và một tháp đồng hồ, tổng 22 vị trí công
trình trong layout; 32 tuyến/đoạn đường gồm cả sân và lối vào nhà. 128 cây
rừng và 128 collider tiếp tục dùng cùng danh sách lọc; không sửa các GLB
thành phố đang có thay đổi riêng của người dùng.

## Nguồn và dựng lại

sources.json/dimensions.json trong assets/models/octopath_town lưu đủ 33
prefab: scene nguồn, hướng quay, kích thước và tỷ lệ. build_octopath_townkit.gd
cho phép collision=none với biển treo/hoa trang trí, giữ collider thân cho
nhà và vật thể trên đất. Không chỉnh mesh/UV hoặc tạo texture mới.

city_blocks.json giữ vị trí nhà, đường và nhóm decorations. Generator
build_city_scene.py đọc danh mục prefab, đặt biển theo độ sâu thực của nhà
và dựng các chi tiết chợ/vườn. Street builder hiện có xuất streets.tscn với
layout mới. Các lệnh và quy trình dựng lại ở [CITY_BLOCKS.md](CITY_BLOCKS.md).
Scene runtime không phụ thuộc proposal hay thư mục export game bên ngoài.

## Kiểm tra và ảnh

Đã kiểm tra cú pháp, import Godot và render toàn cảnh/chợ/vườn/khu nhà/sân
tháp ở 15:36 và 22:00. Đã xem hướng/tỷ lệ asset mới; loại các mẫu tượng/card
quá phẳng hoặc cụm hoa không phù hợp khỏi bản tích hợp. Runtime vẫn ghi
128 collider rừng. Không chạy bộ test tự động; chưa rà từng va chạm bằng
chạy/lăn/nhảy hoặc đo FPS trên nhiều thiết bị.

- [Toàn cảnh](screenshots/city-life/overview.png).
- [Chợ](screenshots/city-life/market.png).
- [Bàn ghế trong vườn](screenshots/city-life/garden.png).
- [Sân đồng hồ](screenshots/city-life/civic-square.png).
- [Sân đồng hồ ban đêm](screenshots/city-life/civic-night.png).
