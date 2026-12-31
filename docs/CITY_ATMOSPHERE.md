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
