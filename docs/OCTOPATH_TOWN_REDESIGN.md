# Thiết kế lại thành phố với asset Octopath

ĐÃ TÍCH HỢP — người dùng yêu cầu thiết kế lại map, cho phép bố cục mới và
đã cho phép tự duyệt asset. Map giữ đường lên đền/kênh/địa hình nền, thay
khu dân cư và tổ chức lại trung tâm thành ba vùng dễ đọc.

| Vùng | Bố trí mới |
| --- | --- |
| Quảng trường | Đài phun tượng và mặt nước động ở giữa; bỏ bốn quầy chắn vòng quanh, chừa đường đi từ cầu lên hai tuyến thang |
| Chợ phía tây | Bốn quầy mái gỗ quay về camera, giỏ cam/rau trên hòm, thùng và xe hàng; mặt lát rộng nối nhà phía tây và đường kênh |
| Vườn phía đông | Ghế quay vào khoảng nghỉ, cây và bồn hoa; nối công trình hội quán, cầu vườn và quảng trường |
| Phố ven kênh/phía nam | 21 công trình mái ngói đá chia ô phố; thêm phố ngang và nhánh đường nối nhà, giảm cách xếp hai dãy đối xứng cũ |
| Đêm | Đèn đường chuyển vị trí theo lối đi, đèn hiên ấm và ánh xanh nhẹ quanh đài phun, dùng đồng hồ ngày/đêm hiện có |

## Tài nguyên và gameplay

33 loại prefab tại assets/models/octopath_town/, tổng 142 instance nhập từ
thư viện Octopath trong map. Dùng normal map đã chuyển khi có và shader nước
Godot cho đài phun. Giữ tài nguyên nguồn/UV; không ghi đè các GLB thành phố
đang có thay đổi riêng của người dùng. Bản kit có collider thân/box đơn giản,
phần mái và tán cây không cản đường. Tránh đặt quầy/ghế vào dải thang ±10,1 m.

Điểm xuất phát, hệ di chuyển/chiến đấu, hai cầu kênh, cửa E vào đền và điểm
trở về giữ cơ chế có sẵn. Khu nhà/chợ mới là cảnh quan, chưa có giao dịch hoặc
nội thất. Không thêm nhạc, dependency hoặc thay kiến trúc project.

## Dựng lại

`python3 tools/build_city_scene.py` dựng scene từ bố cục trong generator và
metadata địa hình/sân hiện có. Sau đó chạy `godot --headless --editor --path . --import`.
Prefab có hướng dẫn tái dựng trong README của bộ model; không cần công cụ
trích xuất Octopath hoặc dữ liệu ngoài repo khi chơi.

## Ảnh và kiểm tra

- [Toàn cảnh](screenshots/octopath-town/overview.png).
- [Quảng trường](screenshots/octopath-town/plaza.png).
- [Chợ](screenshots/octopath-town/market.png).
- [Vườn](screenshots/octopath-town/garden.png).
- [Ban đêm](screenshots/octopath-town/night.png).

Ảnh chụp viewport Godot Compatibility. Đã kiểm tra cú pháp Python/GDScript,
import project và render các vùng với camera chơi ở 15:36/22:00; hình toàn
cảnh dùng camera riêng để đọc bố cục. Không chạy test tự động; chưa rà từng
mép va chạm bằng chạy/lăn/nhảy hay đo FPS trên nhiều thiết bị.

Mạng ô phố, vỉa hè và đường bám địa hình đã được bổ sung; xem [CITY_BLOCKS.md](CITY_BLOCKS.md) và ảnh mới tại đó.

Đã thêm cửa hiệu, bàn ghế và sân tháp đồng hồ; xem [CITY_LIFE.md](CITY_LIFE.md).
