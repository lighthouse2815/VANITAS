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
