# Ánh sáng thành phố và Đền Tro

Thông số thành phố hiện tại và ảnh mới: [ánh sáng/nước theo tham khảo Octopath II](OCTOPATH_LIGHT_WATER.md).
Các mục bên dưới ghi lại những lượt chỉnh trước.

Hướng mới tăng tương phản giữa nền lạnh tối và nguồn sáng vàng ấm. Đêm giữ
các khoảng tối; đường đi được dẫn bằng đèn, cửa sổ và chậu lửa thật trong scene.
Không đổi renderer Compatibility hoặc thêm dependency.

## Thành phố

- `scripts/city_lighting.gd`: nắng ấm và bóng sâu hơn; năng lượng ánh trăng
  ban đêm giảm từ 0,44 xuống 0,085, sáng nền từ 0,32 xuống 0,045.
- Đèn và cửa sổ sáng dần theo đồng hồ. Mỗi đèn dao động nhẹ với pha riêng;
  ánh cửa sổ chiếu một vùng nhỏ trước mặt nhà.
- Bổ sung hai đèn trên cầu và hai chậu lửa trước nhà thờ bằng asset sẵn có.
- Bốn đèn gần nhân vật có bóng động CubeMap; đèn xa giữ ánh sáng và giảm
  bóng theo khoảng cách. Nguồn sáng đặt dưới vỏ đèn để không tự bị che khuất.
- `tools/build_city_scene.py` giữ cấu hình và vị trí; dựng lại scene bằng
  `python3 tools/build_city_scene.py`.

## Đền Tro

- Ánh nền và ánh lạnh tổng thể giảm để vùng sáng từ chậu lửa làm điểm nhấn;
  vẫn giữ chút ánh xanh để đọc hình nhân vật và kiến trúc.
- Chậu lửa chiếu sáng rộng hơn, có bóng đổ; shader lửa tăng emission.
  `AnimationPlayer` tiếp tục điều khiển flicker, `brazier_light.gd` chỉ đặt
  pha bắt đầu theo vị trí để các ngọn lửa không nhấp nháy đồng loạt.
- Đài lửa vẫn sáng mạnh hơn sau khi tương tác E; không thay cơ chế chiến đấu,
  tương tác hoặc va chạm trong đền.

## Vật liệu và hậu kỳ

Shader HD-2D chia nấc phản ứng bề mặt, giữ falloff và bóng đổ mượt. Phần
`light()` theo quy ước Godot: không nhân albedo thêm lần nữa, chuẩn hóa
LIGHT_COLOR và dùng SPECULAR_AMOUNT. Tham khảo [spatial shader của Godot](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html#light-built-ins).

Dùng SSAO và glow có sẵn, glow tập trung vào vùng sáng mạnh. Chỉ dùng các
tham số được renderer hỗ trợ; xem [Godot Environment](https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html).
Giới hạn omni light trên mỗi object tăng lên 16 để sàn lớn nhận đủ ánh đèn;
đây là [thiết lập Compatibility](https://docs.godotengine.org/en/stable/classes/class_projectsettings.html#class-projectsettings-property-rendering-limits-opengl-max-lights-per-object).

## Kiểm tra trực quan

N đổi buổi, P dừng/tiếp tục giờ. So sánh lúc 16:00 và 22:00; đi từ vùng
đèn ra chỗ tối, đứng trên cầu và gần chậu lửa để xem bóng và độ rõ nhân vật.
Các ảnh trong `screenshots/lighting/` là viewport Godot 1280 × 800, không
chỉnh bằng imagegen. Đã import và render trực tiếp; chưa đo FPS đa thiết bị.

- [Đêm trước khi chỉnh](screenshots/lighting/before-night.png).
- [Ban ngày lúc 16:00](screenshots/lighting/city-day.png).
- [Ban đêm lúc 22:00](screenshots/lighting/city-night.png).
- [Ánh lửa trong Đền Tro](screenshots/lighting/temple-fire.png).

## Sân nhà thờ trên cao

Bộ sân đã duyệt được tích hợp trong `scenes/city.tscn` và generator.
Diorama HD trở thành mặc định, tắt dither ở chế độ này, giảm blur/viền tối.
Nắng và trăng đổi yaw để nắng chiều chiếu mặt đứng nhà thờ; ánh nền ban đêm
ở mức 0,14, ban ngày có hậu kỳ ở mức 0,28. Chu kỳ, cửa sổ và đèn tiếp tục
được điều khiển bởi `WorldClock` và `city_lighting.gd`.

## Giữ nét nhân vật

Sprite ronin tiếp tục dùng nearest và ảnh nguồn không có mipmap. Camera
mặc định dùng FOV 18° ở thành phố, 24° trong đền để nhân vật lớn hơn trên
màn hình. Zoom chuột vẫn giữ giới hạn 16–38°.

Hậu kỳ thành phố nhận vùng nét theo vị trí nhân vật chiếu lên màn hình,
cập nhật cả khi camera di chuyển, zoom hoặc nhân vật nhảy. Trong vùng đó,
shader giữ mẫu ở độ phân giải gốc và bỏ blur, bloom, dither, chia nấc màu.
Ánh sáng, che khuất bởi cảnh 3D và phần hình sprite không thay đổi. Vùng nét
là một ellipse có rìa chuyển mềm, không phải mask tách riêng từng pixel của sprite.
