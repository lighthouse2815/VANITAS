# Bụi, tia nắng và chiều sâu cảnh quan

Tiếp tục từ [ánh sáng/nước](OCTOPATH_LIGHT_WATER.md), tham khảo trực tiếp
cảnh Octopath II người dùng đang mở: bụi/phấn trôi, tia nắng qua tán cây,
cảnh xa chìm dần trong sương. Dùng lại texture trong thư viện cục bộ;
không dùng ảnh chụp game gốc làm background runtime.

## Không khí

`scenes/city_atmosphere.tscn` có ba trường CPUParticles3D, tổng 288 hạt:
160 hạt gần, 110 hạt xa và 18 hạt bokeh tiền cảnh. Hạt sinh trong thể tích
hữu hạn quanh người chơi, tồn tại trong tọa độ thế giới để không kéo cả
màn bụi theo nhân vật. Chúng trôi chậm, đổi cỡ và tan dần theo tuổi.
Tái sử dụng FxTX_Bokeh_B.png; billboard giữ tỷ lệ để hạt nhỏ đúng kích cỡ.

Độ sáng bụi đổi theo giờ; đêm giảm còn ánh lấp lánh nhẹ gần đèn. Đây là
điều khiển màu trường hạt theo môi trường, không phải dò shadow từng hạt.
Giữ WorldClock ở trạng thái P không làm bụi và gió dừng lại.

Sáu light card định vị tại chợ, vườn và phố, dùng mask T_GodRay_Mask01.png.
Chúng xoay theo hướng mặt trời, tắt khi mặt trời xuống và dùng depth buffer
để mờ ở điểm chạm geometry. Tính lại depth theo NDC OpenGL của Compatibility;
tham khảo [Godot depth reconstruction](https://docs.godotengine.org/en/stable/tutorials/shaders/advanced_postprocessing.html).
Đây là light card tạo hình, không phải ray marching volumetric hoặc tia sáng
tự dò mọi khoảng trống của tán cây. Các collider/gameplay không đổi.

Hai lớp sương mây mỏng đặt sâu trong thung lũng, màu đổi ngày/đêm, dùng
T_Noise_Cloud.png. Chúng chịu che khuất bởi geometry, không phủ HUD.

## Nguồn và kiểm tra

Dựng lại scene hiệu ứng bằng Godot có sẵn:

```bash
godot --headless --path . --script tools/build_city_atmosphere.gd -- res://art_source/proposals/NEW_PROPOSAL/city_atmosphere.tscn
```

Xem proposal rồi đưa scene sang scenes/city_atmosphere.tscn; generator thành
phố đã tham chiếu scene này. Không có dependency mới. Có thể chỉnh node
và material bằng Godot Editor.

Đã kiểm tra import, cú pháp generator và render quảng trường/chợ/vườn/phố,
ban ngày và ban đêm trên Compatibility. Không chạy test tự động. Chưa đo
FPS đa thiết bị; mức hiệu ứng dùng lượng hạt cố định và không thêm viewport.

## Hậu cảnh và khung hình

`assets/data/city_backdrop.json` đặt ba vùng rừng ở sườn tây, sườn đông và
sườn núi phía bắc. Generator lấy cao độ từ lưới địa hình hiện có, dùng seed
cố định, tránh mặt nước, dốc đứng và cây quá sát nhau. `count` là giới hạn
sinh tối đa trong vùng; chỉ lưu những vị trí hợp lệ. Lượt hiện tại thêm
75 cây, tổng 203 cây rừng, cùng 203 collider thân theo một danh sách.
Các vùng mới nằm phía bắc các đường mòn chính; cây dùng lại MultiMesh theo
ô 24 m của city_forest.gd, không thêm bộ dựng rừng thứ hai.

Khung hình cơ sở và cửa sổ mặc định là 1920 × 1080. Canvas mở rộng theo
kích thước cửa sổ để không ép về khung 16:10. Camera thành phố vẫn nhìn
chếch 25°, FOV mặc định 24° để thấy thêm kiến trúc và cảnh quan; cuộn chuột
vẫn dùng giới hạn 16–38°. Hậu kỳ làm mềm tiền/hậu cảnh ở mép khung, giữ vùng
nét quanh người chơi. Đây là blur tạo hình theo vị trí màn hình, không phải
bokeh DOF dựa trên depth của mọi vật thể.

Đã render viewport riêng cố định 1920 × 1080 để ảnh không phụ thuộc việc
trình quản lý cửa sổ desktop chia ô; đã kiểm tra quảng trường/vườn/chợ/phố,
15:36 và 22:00. Ảnh toàn cảnh dùng camera quan sát riêng, khác camera chơi.

- [Khung nhìn chơi](screenshots/city-atmosphere/plaza.png).
- [Vườn và bụi nắng](screenshots/city-atmosphere/garden.png).
- [Đêm](screenshots/city-atmosphere/night.png).
- [Hậu cảnh rừng và sương](screenshots/city-atmosphere/background.png).
