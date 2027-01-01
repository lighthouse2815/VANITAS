# Quy hoạch mở rộng thành phố

Ba khu đã chuyển sang các map được duyệt từ Canalbrine, Clockbank và Timberain.
Xem [cách vào khu, cửa H01–H12 và giới hạn chuyển đổi](CITY_DISTRICTS.md).
Các tuyến và tọa độ dưới đây ghi lại bản quy hoạch trước khi thay mặt tiền.

Sơ đồ dùng hệ trục của bản đồ M trong game. Đi lên tăng X, sang phải tăng Z.
Tọa độ dưới đây viết theo thứ tự (X, Z), đơn vị mét. Nền lấy từ lưới cao độ
1 m lưu cục bộ trong `.godot/floorcoords` và đường bao `STREET_EDGE` của
`scripts/octopath_city.gd`. Tia đo từ trên xuống có thể chạm mái, lan can
hoặc đồ vật. Đường trắng chỉ hướng nối dự kiến trên phố cũ. Mọi tuyến cần
được kiểm tra ở tầm chân nhân vật trước khi mở.

## Các điểm nối trong quy hoạch ban đầu

| Điểm | X, Z | Cao độ sàn gần nhất | Xử lý dự kiến |
|---|---|---|---|
| A | −56, 58 | −3,0 | Mở một đoạn lan can, nối sàn ngoài ở −2,8 |
| B | −36, −5 | −4,0 | Giữ đóng vì mặt cao tới +6 ngay sau ranh |
| C | −21, 13 | −1,9 | Làm sàn mới về phía Z âm qua khoảng trống |
| D | 18, 2 | 0 | Nối chân thang hiện có, giữ chiếu nghỉ ngang |
| E | 24, 61 | +4,5 | Giữ đóng vì dãy công trình cao ngay phía sau |
| F | −63, 22 | −2,9 | Mở mới, giữ mép đường cách phần nền cao ở Z = 26 |
| G | 12, 96 | +3,7 | Nối mới từ đầu trên sân phía đông |
| H | −3, 96 | +3,7 | Nối mới từ đầu dưới sân phía đông |

## Ba tuyến đi bộ hai chiều

Lòng đường chính rộng 4 m, lối vào từng nhà rộng 2 m. Các tọa độ là tim
đường và tâm lô, chưa phải vị trí đặt mesh. Mỗi tuyến quay về một cửa khác
trên phố cũ. Giữ phím E cho cửa nhà và hội thoại.

1. **Phố dân cư** đi từ F qua (−76, 22), (−76, 58) rồi về A.
   Giữ sàn quanh −2,9 m. Dời hàng nhà nền ở Z = 80 và những đoạn lan can
   tại Z = 73 chắn tuyến A trong `city_outskirts.gd`. Bổ sung sàn chịu
   va chạm vì các khối nền trang trí hiện chỉ có mesh.
   H01–H05 ở X = −85, lần lượt Z = 16, 28, 40, 52, 64.
   Bố trí nhà đơn, nhà gia đình, nhà người già, nhà làm vườn và nhà cho thuê.
   Chừa sân giếng phía đối diện H03, ngoài lòng đường.
2. **Phố thợ** từ C qua (−21, −21), (18, −21) rồi về D.
   Tăng cao độ 1,9 m dọc đoạn 39 m, độ dốc trung bình khoảng 4,9%.
   H06–H09 ở Z = −30, lần lượt X = −18, −7, 4, 15 cho thợ rèn,
   thợ may, dược sĩ và thợ mộc. Dời cảnh nền ở Z = −15 chắn đường về D.
3. **Vườn cao** từ G qua (12, 118), (−3, 118) rồi về H.
   Giữ cao độ +3,7 m và dời hàng nhà nền tại Z = 109.
   H10 thương nhân ở (23, 104), H11 học giả ở (23, 118),
   H12 quý tộc ở (−14, 118). Giữ sân giữa hai nhánh làm vườn.

## Bố cục trong game

Các tọa độ trên thuộc bản quy hoạch. Khi dựng, tim lối F chuyển sang Z = 24
để tránh nhà cũ. Dãy nhà dân chuyển sang phía đối diện giếng để người chơi
thấy mặt tiền. Phố thợ có dốc liên tục. Ba dinh nằm quanh sân phía đông.
Ngưỡng cửa ngoài phố hiện nằm trong `SPECS` của `scripts/city_districts.gd`.
`DOORS` của `octopath_city.gd` giữ vị trí nội thất.

Mở **M**, dùng **Tab** chuyển giữa trung tâm, phố dân cư (H01–H05),
phố thợ (H06–H09) và vườn cao (H10–H12). Nhấn số tương ứng để ghim,
**0** để bỏ ghim. Đứng trước cửa và nhấn **E**. Để ra, quay lại ngưỡng cửa
và nhấn **E** lần nữa.

## Khám phá nhà

[Ảnh 12 mặt tiền](../art_source/proposals/city-homes-v1/streets.jpg) · [Ảnh 15 phòng](../art_source/proposals/city-homes-v1/interiors.jpg)

| Nhà | Đặc điểm |
|---|---|
| H01 | Nhà ven ngõ có giỏ cá, thùng và rương |
| H02 | Hai giường, nôi và ghế trẻ em |
| H03 | Lò sưởi, ghế bập bênh và đồng hồ |
| H04 | Vườn trong nhà và ghế dài |
| H05 | Hai giường khách, rương hành lý và tủ chung |
| H06 | Lò rèn, đe, bễ và bàn thợ |
| H07 | Khung dệt, guồng sợi và ma nơ canh |
| H08 | Giường khám, bàn cân và ống nghiệm |
| H09 | Gỗ xẻ, rìu và ghế thợ mộc |
| H10 | Quầy hàng, két và phòng nghỉ có bàn sổ sách |
| H11 | Bàn chép sách và thư viện riêng trên tầng hai |
| H12 | Đàn piano, phòng tiếp khách và phòng ngủ riêng |

Trong H10–H12, đến chân cầu thang và nhấn **E**. Trở lại ngưỡng cửa
trên tầng hai và nhấn **E** để xuống. Hai tầng dùng cùng tọa độ trong
hai nhánh cảnh riêng, chỉ tầng hiện tại hiển thị và có va chạm.

## Gắn cư dân

Mã H01–H12 tương ứng các khóa số nguyên 1–12 trong `HOMES` và `rooms`.
Hai phòng 4847 và 4848 cung cấp khung nhà, bếp và bộ giường.
`scripts/home_interior.gd` đặt đồ theo từng căn ở lần ghé đầu tiên.
Các điểm sinh hoạt được tạo ngay khi tải thành phố.
Với H10–H12, dùng `upper_rooms[id]` cho cư dân ở tầng hai và điểm
`Bed` trên tầng đó. Điểm `Stairs` ở tầng trệt dẫn lên phòng ngủ.

Trong `_populate_rooms()`, lấy vị trí từ `rooms[id].get_node("Spawn").position`
và truyền trực tiếp cùng `rooms[id]` vào `_spawn_resident()`. Các điểm còn lại
là `Entrance`, `Bed`, `Dining`, `Work`, `Rest`. Điểm cửa ngoài phố hiện lấy từ
`districts.door_position(id)` trong khu đang mở.
`DOORS` giữ tọa độ nội thất để tái sử dụng phòng đã có.
Các điểm chỉ định vị trí, chưa có lịch hay hành vi tự động cho NPC mới.
