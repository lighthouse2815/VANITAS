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
