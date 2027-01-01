# Thư viện dùng chung VANITAS

Các scene tham chiếu trực tiếp mô hình và texture trong hai thư mục nguồn.
Giữ nguyên đường dẫn `assets/octopath1/` và `assets/octopath/`.

| Nhóm | Bản I | Bản II | Cách dùng |
| --- | ---: | ---: | --- |
| buildings | 3 | 3 | Kéo scene vào bản đồ. Godot tạo va chạm tam giác tĩnh khi chạy. Tắt Collision Enabled nếu bản đồ đã có va chạm. |
| nature | 6 | 5 | Kéo scene vào bản đồ rồi chỉnh Amplitude. Đặt bằng 0 để dừng gió. |
| effects | 85 | [Bộ FX có sẵn](../octopath/material_adaptations/fx_library/README.md) | Kéo scene vào vị trí phát. Có thể dùng riêng material .tres. |

Nhà dùng toàn bộ hình học để va chạm, kể cả mái và cửa. Kiểm tra lối đi khi
thiết kế màn chơi. Cây chỉ có chuyển động hình ảnh. FX là mẫu mesh và shader,
không tự hủy, gây sát thương hoặc mô phỏng đầy đủ bộ phát Unreal.

Các clip nhân vật có sẵn dưới `animations/` trong mỗi bộ. Gọi `play()` trên
AnimatedSprite3D khi cần phát. Xem [ba khu rừng và đấu trường bản I](../octopath1/restoration/README.md)
và [scene có vật liệu nâng cấp bản II](../octopath/material_adaptations/README.md).

## Tìm tài nguyên trong Godot

Mở bảng **Thư viện VANITAS** ở cạnh dưới trình chỉnh sửa Godot 4.7.
Nếu hàng tab bị thu hẹp, dùng mũi tên ở cuối hàng để cuộn sang phải.
Có thể bật lại plugin từ Project Settings → Plugins.

1. Gõ từ khóa như `tree forest`, `house`, `lightning` hoặc `T_Forest_L`.
   Các từ được đối chiếu với cả đường dẫn, không phân biệt chữ hoa và chữ thường.
2. Chọn bản I hoặc II và loại tài nguyên. Bật **Đóng gói** để chỉ xem scene
   `.tscn`, gồm cả các scene chuyển đổi sẵn và các gallery. Bỏ chọn để xem
   thêm file nguồn dùng được trong Godot. Dùng ‹ và › để chuyển từng 100 mục.
3. Chọn một hàng để xem trước. Kéo ngang để xoay mô hình, cuộn để zoom.
   Bấm **Phát** để nghe âm thanh hoặc xem video. Các bản đồ nạp bằng script
   cần mở scene và nhấn F6. Không phải mọi loại tài nguyên đều có thumbnail.
4. Kéo trực tiếp scene vào cây node hoặc vùng 3D, kéo tài nguyên vào thuộc
   tính tương ứng trong Inspector. **Định vị** chọn file trong FileSystem.
   Nhấp đúp để mở hoặc dùng **Sao chép đường dẫn** nếu cần gọi bằng mã.

Bảng tra cứu dùng chỉ mục FileSystem của Godot và phân loại theo tên,
thư mục và phần mở rộng. Tìm trên toàn bộ thư viện nếu một mô hình nằm
ngoài nhóm dự kiến. Scene trong `restoration/` có camera và điều khiển
riêng, nên mở độc lập. Chỉ plugin trình chỉnh sửa dùng bảng này.
