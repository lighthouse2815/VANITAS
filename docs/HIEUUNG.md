# Hiệu ứng thực địa HD2D (`scripts/field_fx.gd`)

`FieldFX` dùng `get_parent()` để lấy `Player` (`CharacterBody3D`), kết nối tín hiệu `footstep`, đọc `GroundProbe`, `camera`, `facing`, `velocity`, `is_dead`, và tự chạy sau `_process` của các script map (`process_priority = 200`).

---

## 1. Minimap trực tiếp

- Vị trí: **góc phải dưới** (`CanvasLayer` tầng `6`, khung `188 × 188 px`), tự ẩn khi mở menu tạm dừng (`GameMenu`), khi màn hình tải đang hiện (`Interface/Loading`), hoặc khi đang chiếu camera điện ảnh boss.
- Tối ưu: cache sẵn polygon đường phố `STREET_EDGE` của New Delsta và dải sông `_bend(z)` của Suối Bạc; chỉ quét con trực tiếp của scene và node `Enemies` mỗi `0,25 giây` (không dùng `find_children` đệ quy); vẽ lại khoảng `30 FPS` (`0,033 giây`).
- Hiển thị:
  - **Nhân vật**: mũi tên xanh ngọc tại tâm, xoay 8 hướng theo `player.facing`.
  - **Địch thường**: chấm đỏ, lớn hơn và sáng cam khi đang truy đuổi / báo đòn / tấn công (`state` `1`, `2`, `3`).
  - **Boss** (`enemy.boss == true`): hình thoi đỏ/cam kèm vòng cảnh báo nhấp nháy; tự ghim sát mép nếu hơi xa tầm radar.
  - **Điểm đến ghim (`M`)**: hình thoi hoặc mũi tên xanh ngọc lấy từ `GameMenu.destination` / `GameMenu.target`, hiện tên và khoảng cách bên dưới khung; tự ghim mép khung khi ở ngoài bán kính.
  - **Mốc ngữ cảnh**: cổng dịch chuyển, NPC chính, cửa nhà, đài lửa chưa khơi, rương Hang Tro, đèn đường cần thắp, điểm săn Bạch Lang.
- Phân tách vùng: không hiển thị địch khác tầng/vùng (nhà trong phố, Hang Tro, Làng Đèn, và **vùng tuyết `x` từ `240` đến `280`** ở Silverwood).
- Hướng trục minimap tự động khớp hướng camera: riêng `octopath_city` dùng `(+Z, -X)` khớp đúng `game_menu.gd` và `player_health_hud.gd`.

## 2. Dấu chân khi ướt, bùn hoặc tuyết

- Dùng **1 `MultiMeshInstance3D` ring buffer 64 dấu chân** (`1` draw call duy nhất, `custom_aabb` lớn bao trọn vùng mở rộng) và shader nội tuyến vẽ dáng mũi/gót giày, không cần tạo asset ảnh ngoài.
- Dùng **1 `CPUParticles3D` tái sử dụng** (`8` hạt, `one_shot`) để bắn nước, vụn bùn hoặc tuyết nhẹ khi bước chân chạm đất.
- Cập nhật độ mờ alpha theo chu kỳ `0,05 giây` (`20 Hz`) và chỉ duyệt khi còn dấu chân sống.
- Quy tắc bề mặt:
  - **Tuyết (`SNOW`)**: tại `silverwood` khi `240.0 <= x <= 280.0` (luôn được xử lý như ngoài trời kể cả khi `room_index()` cũ trả về `>= 0`). Dấu xanh xám lạnh, giữ `16 giây`.
  - **Bùn (`MUD`)**: tại `silverwood` ngoài trời (`x < 60.0`), quanh bờ Suối Bạc (`|x - _bend(z)| <= 8.5`) hoặc khu ẩm gần thác (`z < -5.0` và `|x - _bend(z)| <= 11.5`). Dấu nâu ẩm, giữ `12 giây`.
  - **Ướt (`WET`)**: tại `silverwood` trên mặt cầu gỗ (`|z - 3.0| < 1.65`, `|x| < 3.4`), hoặc bất kỳ scene nào có thuộc tính `wetness > 0.14` (như `octopath_city` khi trời mưa). Dấu sẫm bóng nhẹ, giữ `6,5 giây`.
  - Khi vào nhà (`indoor_id != 0` ở New Delsta hoặc vào shop Làng Đèn), tạm ẩn `FootprintPool` và không tạo dấu mới.

## 3. Camera điện ảnh lúc gặp boss (có trả camera)

- Kích hoạt **một lần cho mỗi boss sống** trong phiên khi người chơi tiến vào phạm vi `max(detect_range + 2.5, 8.5) m` trong cùng vùng/tầng (ví dụ: Chúa Tro ở Hang Tro, Bạch Lang ở Rừng Bạc, hoặc bất kỳ kẻ địch nào có `boss == true`).
- Ba pha mượt (easing bậc 5):
  1. `APPROACH` (`0,85 giây`): trượt camera từ góc gameplay tới góc thấp chéo trước boss (có raycast `collision_mask = 1` rút ngắn nếu vướng tường hang/vách đá).
  2. `HOLD` (`1,35 giây`): dolly-in chậm, thu nhẹ FOV xuống `78%`, hiện thanh letterbox đen và tên boss màu vàng đồng.
  3. `RETURN` (`0,85 giây`): nội suy mượt từ góc điện ảnh về đúng góc camera gameplay hiện tại của scene (`CameraRig` ở Silverwood/Đền/Thành phố cũ hoặc `Camera3D` trực tiếp ở New Delsta), khôi phục chính xác `transform`, `fov`, `near`, `far`.
- Tạm dừng physics của người chơi, boss và địch trong bán kính `13 m` khi chiếu; luôn mở khóa và trả camera kể cả khi boss bị hạ, người chơi chết hoặc thoát scene (`_exit_tree`).
- Có thể **bỏ qua** đoạn chiếu bằng `Space`, `Enter`, `E` hoặc chuột trái.
- Ở `silverwood`, cập nhật tạm `sharp_focus` trên `Post/Focus` bám theo boss trong lúc chiếu rồi trả về player.

## 4. Ánh sáng HD2D

Tối ưu riêng cho renderer `gl_compatibility`, không bật SSAO nặng hay blur toàn màn hình mới:

- **Tinh chỉnh `Environment` & bóng đổ một lần** (chỉ áp dụng ở `octopath_city` và `silverwood` để không xung đột với cấu hình sẵn có của `city.tscn` và `main.tscn`):
  - `tonemap_mode = ACES`, `tonemap_exposure = 0.96`.
  - `glow_enabled = true`, `glow_intensity = 0.44`, `glow_bloom = 0.04`, `glow_hdr_threshold = 0.95`.
  - `adjustment_enabled = true`, `adjustment_contrast = 1.07`, `adjustment_saturation = 1.05`.
  - `Sun` dùng `SHADOW_PARALLEL_2_SPLITS`, `directional_shadow_split_1 = 0.45`, `shadow_blur = 1.8`, `shadow_opacity = 0.82`.
- **1 đèn viền/đèn lồng nhân vật (`HD2DRimLight`)**: `light_cull_mask = 2` (chỉ chiếu sprite nhân vật, không làm sáng sàn), không đổ bóng; tự đổi màu theo giờ `WorldClock` (ngày ấm, hoàng hôn cam, đêm hổ phách nhấp nháy nhẹ), Hang Tro/Đền Tro (cam ấm) và vùng tuyết Silverwood `240..280` (xanh băng dịu).
- **1 hệ hạt không khí (`HD2DMotes`)**: `36` hạt nhỏ không bóng, tự chuyển chế độ theo vị trí và thời gian: **tuyết rơi** (vùng tuyết Silverwood), **bào tử xanh** (Hang Tro), **tro than hồng** (Đền Tro), **đom đóm vàng** (ban đêm trời khô), hoặc tắt khi trong nhà / mưa lớn.
- **Sắc độ khí quyển nhẹ**:
  - Với scene chưa có `hd2d_post.gdshader` (`octopath_city`, `main`): thêm 1 `ColorRect` shader toán học thuần (`0` lần đọc `screen_texture`) để tạo vignette và ánh rò góc trên nhẹ theo giờ. Ở `main.tscn`, overlay đặt tại `layer = 0` để nằm dưới `Interface`.
  - Với `silverwood` (đã có `Post/Focus`): tinh chỉnh trực tiếp `shadow_tint`, `highlight_tint`, `vignette_strength`, `bloom_strength` theo giờ, Hang Tro và vùng tuyết `240..280`.
