# Ánh sáng môi trường và dòng nước

Tham khảo [ảnh Canalbrine trong Octopath II](https://www.neoseeker.com/octopath-traveler-ii/walkthrough/Town_Canalbrine):
nắng vàng dịu, vùng râm xanh xám, đêm có ánh cửa sổ/đèn ấm và nước xanh đậm
với gợn sáng mảnh. Đây là điều chỉnh trên renderer Compatibility và scene
VANITAS hiện tại, không phải bản sao hệ render Unreal của game gốc.

## Ánh sáng

- Nắng bớt cam gắt; ánh nền xanh xám giảm sắc tím, bóng đổ sâu và mềm hơn.
- Giảm sắc xanh lam bão hòa của trăng, giữ nền đêm đọc được và đèn/cửa sổ
  làm điểm nhấn ấm. Chuyển màu liên tục theo WorldClock, giữ phím N/P/V.
- Sương xa bắt đầu từ 55 m, màu và khoảng kết thúc đổi theo ngày/đêm;
  lớp màu hậu kỳ giữ vùng tối xanh than và vùng sáng ngà.
- Chỉ chỉnh scripts/city_lighting.gd, không đổi camera, gameplay, mesh hoặc
  GLB đang có thay đổi riêng của người dùng.

Đã import dự án và render các góc quảng trường, cầu, suối, thác và phố ở
15:36, 18:00, 22:00 không có lỗi script/render. Không chạy test tự động.
Chưa đo FPS nhiều thiết bị.

- [Ngày](screenshots/environment-water/environment-day.png).
- [Đêm](screenshots/environment-water/environment-night.png).

## Kênh, suối, hồ và thác

`city_stream.gdshader` và `natural_waterfall.gdshader` dùng năm texture sẵn
trong thư viện cục bộ:

- `Environment/Resource/Water/Texture/T_Water_Ripple_Directional_Noise.png`:
  hai lớp normal cuộn lệch tốc độ.
- `UltimateRiverTool/Textures/T_Caustics_BC.png`: vân sáng mảnh chuyển động
  trên mặt nước; đây là lớp tạo hình bề mặt, không phải caustics chiếu thật
  xuống đáy sông.
- `UltimateRiverTool/Textures/T_FoamBubbles_BC.png`: bọt rải sát bờ và chân thác.
- `Environment/Resource/Water/Texture/EnvWtrTX_SeaRefColor_cl.png`: màu phản
  chiếu bầu trời với biến dạng gợn/Fresnel, giảm sáng theo giờ đêm.
- `UltimateRiverTool/Textures/T_FlowTexture_BC.png`: các dải nước thác.

Không dùng SSR/phản chiếu hình học nhà cửa; màu phản chiếu là atlas tạo hình
có sẵn và các điểm sáng specular từ đèn/nắng thực trong scene. Không thêm
viewport render phụ hoặc thay renderer để tránh tăng chi phí dựng cảnh.

Dòng kênh và suối cuộn dọc UV của mesh, không dùng hướng chung cho mọi khúc
cong. Đã đối chiếu UV trong GLB: V giảm về phía hạ lưu; thác cũng cần chiều
cuộn dương để họa tiết đi xuống. Mặt nước tại hồ tròn và ngoài biển dùng UV
theo thế giới, không áp viền mờ ngang của dải sông. Đài phun chỉ thay hai
surface nước bằng material riêng, giữ phần đá và collider.

Các shader `natural_stream.gdshader` / `court_waterfall.gdshader` cũ giữ
nguyên để các material thư viện đã chuyển đổi tiếp tục hoạt động. Material
thành phố dùng shader mới qua `assets/materials/natural_map/`; các bản sao
hồ/biển/đài phun được `city_lighting.gd` cập nhật theo WorldClock.
Không sửa geometry địa hình, đường bờ hoặc logic rơi xuống nước. Nước không
phải mô phỏng chất lỏng; P dừng đồng hồ, sóng vẫn chuyển động theo thời gian
render như các hiệu ứng môi trường trước đó.

- [Nước kênh ban ngày](screenshots/environment-water/water-day.png).
- [Nước kênh ban đêm](screenshots/environment-water/water-night.png).
- [Thác nước](screenshots/environment-water/waterfall.png).

Giọt bắn chân thác được thu nhỏ, đổi sang màu bọt trung tính và có gradient
mờ khi sinh/tan, thay các hạt xanh lớn trước đó. Generator build_city_scene.py
lưu cấu hình này; dựng lại scene vẫn giữ hiệu ứng nước/ánh sáng mới.
