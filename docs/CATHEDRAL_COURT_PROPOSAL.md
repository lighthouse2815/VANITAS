# Sân nhà thờ HD-2D đã tích hợp

**ĐÃ DUYỆT VÀ TÍCH HỢP** — người dùng xác nhận “tich hop luon di” ngày 30/12/2026.

Bản dựng theo bộ 18 ảnh trong [nghiên cứu tham khảo](REFERENCE_STUDY_2026-12-30.md).
Game tải asset trực tiếp từ `assets/`, không phụ thuộc thư mục proposal cục bộ.
Nguồn và prompt được lưu tại `art_source/city_style/cathedral_court/`.

## Cảnh và đường đi

- Sân rộng 22 m, mặt trước bán ellipse sâu 7,7 m, lan can đá tiện và gờ viền
  nhiều lớp; dưới sân có trụ cao và bốn nhịp vòm rỗng.
- Sân và nhà thờ ở cao độ 13,08 m để hệ trụ hiện trên nền thành phố. Hai lối
  bậc bên hông xuống chiếu nghỉ ở 12 m; mỗi bên nối tiếp tám module cầu thang
  đã có để về quảng trường. Tuyến tiếp cận dài 21,75 m, rộng đi lại 2,56 m;
  đầu dốc khớp mép trước chiếu nghỉ để không mắc vào mặt đứng của sàn.
- Từ quảng trường, đi ra trái/phải đến chân thang, lên sân rồi tới cửa nhà
  thờ để bấm E vào Đền Tro. R vẫn về quảng trường; từ đền trở lại thành phố
  vẫn dùng cơ chế chuyển scene hiện có.
- Nhà, quầy chợ và cây sát hai tuyến thang được dịch để chừa lối. Kênh,
  cầu, quảng trường và điểm xuất phát vẫn thuộc scene thành phố.
- Mặt sân dùng collider convex, cầu thang dùng mặt dốc liên tục thay cho
  từng mép bậc trang trí. Lan can, chiếu nghỉ và trụ có collider riêng;
  vách đá hiện dùng collider của địa hình tự nhiên tích hợp sau đó.

## Vật liệu và ánh sáng

Ba nhóm lát riêng: đá chữ nhật trên sân, đá cuội cho đường và phiến đa giác
cho quảng trường. Vách đá/cỏ dùng lại texture có sẵn. Thác dùng shader động,
khe nước phía trên nay thuộc hệ suối của
[map địa hình tự nhiên](NATURAL_CITY_MAP.md), chân thác có hạt nước.
Hai mesh đá/cỏ rời cũ được ẩn khi import để thay bằng địa hình liên tục.

Diorama HD là chế độ mặc định. V chuyển qua tắt hậu kỳ, Pixel 2× rồi trở lại
Diorama HD. Hướng nắng chiều được chỉnh để chiếu lên mặt đứng nhà thờ; giữ
đồng hồ ngày/đêm, ánh nền lạnh và đèn/cửa sổ sáng khi tối.

## Dựng lại và kiểm tra

```bash
blender --background --factory-startup --python-exit-code 1 --python tools/build_cathedral_court.py
python3 tools/build_city_scene.py
godot --headless --editor --path . --import
```

Nguồn: `art_source/cathedral_court.blend`; GLB:
`assets/models/city/cathedral_court.glb`. Metadata
`art_source/cathedral_court_geometry.json` giữ đường bao, tuyến lan can và
đầu/cuối bậc để generator dựng collider đồng bộ. Bộ model gồm 5 mesh,
39.770 vertex và 76.374 tam giác; không thêm dependency.

Đã kiểm tra cú pháp, import Godot và render tại quảng trường, chân/giữa/đầu
thang, sân, cửa đền và ban đêm. Nhân vật đứng trên bề mặt tương ứng trong
các khung hình; đã bấm E trong cửa sổ game và xác nhận vào Đền Tro. Không chạy test tự động. Chưa rà hết
mọi va chạm khi di chuyển/lăn/nhảy hoặc đo hiệu năng trên nhiều thiết bị.

## Ảnh runtime sau tích hợp

- [Sân ban ngày, nhân vật ở mức zoom mới](screenshots/court/court-day.png).
- [Sân ban đêm](screenshots/court/court-night.png).
- [Chiếu nghỉ nối hai tuyến bậc](screenshots/court/approach-top.png).
- [Quảng trường với vật liệu lát mới](screenshots/court/plaza.png).

Các ảnh là viewport Godot 1280 × 800 của workspace; không chỉnh bằng imagegen.
