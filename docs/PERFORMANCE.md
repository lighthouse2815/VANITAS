# Hiệu năng và cách chạy trên laptop hai GPU

Chạy từ thư mục dự án:

```bash
./tools/run_game.sh
```

Launcher dùng `prime-run` có sẵn khi module NVIDIA đang nạp. Máy không có
điều kiện này chạy Godot bình thường. Không cài driver hoặc thay cấu hình GPU
toàn hệ thống. Các tham số Godot truyền sau launcher được giữ nguyên.

## Nguyên nhân và thay đổi

Bản trước được mở bằng Godot mặc định trên Intel UHD; khi nâng lên 1080p,
khung hình tụt rõ. Cùng scene chạy PRIME thực tế dùng GTX 1650 Max-Q.

Bóng điểm còn vẽ lại mesh địa hình lớn vào cubemap của bốn đèn gần nhân vật.
Giờ địa hình dùng render layer 3, vẫn nhận mọi ánh sáng và đổ bóng nắng/trăng.
Shadow caster mask của đèn phố lấy layer 1: nhà, vật dụng, cây và nhân vật.
Render layer 2 tiếp tục dành riêng cho đèn bù nhân vật, không chiếu sáng sàn.
Chỉ hai đèn gần nhất có bóng động; các đèn khác vẫn chiếu sáng. Nắng và trăng
có hai cascade thay cho bốn, tách tại 45% khoảng đổ bóng.

Giữ 1080p, nước, blur/bloom, rừng và các lớp bụi/tia nắng/sương. Lượt đo khi
ẩn riêng Atmosphere gần như không cải thiện FPS nên không bỏ nhóm hiệu ứng.

## Quan sát runtime

Máy hiện tại: Intel UHD / GTX 1650 Max-Q, Godot 4.7.2 Compatibility.
Đo viewport 1920 × 1080, camera quảng trường, WorldClock dừng ở 15:36 và
22:00, tắt VSync để thấy giới hạn render. Mỗi mẫu đếm frame trong khoảng
hai giây sau bước chờ shader; đây là chẩn đoán ngắn, không phải benchmark
ổn định cho toàn bộ map. Octopath gốc vẫn chạy trên máy trong lúc đo.

| Cách chạy | Ngày | Đêm |
| --- | ---: | ---: |
| Trước, Intel | 16,6 FPS | 10,3 FPS |
| Trước, NVIDIA | 129,7 FPS | 61,7 FPS |
| Sau tối ưu bóng, NVIDIA | 142,4 FPS | 107,2 FPS |

Geometry render cả các lượt bóng ở cảnh đêm giảm từ khoảng 14,8 triệu xuống
2,49 triệu primitive/frame; draw call giảm từ 1.560 xuống 1.026. Chỉ số này
bao gồm vẽ lặp trong shadow pass, không phải số tam giác của asset nguồn.

Đã kiểm tra cú pháp shell, import Godot và render ngày/đêm trên NVIDIA.
Không chạy test tự động. Chưa đo nhiều thiết bị hoặc mọi góc đi lại; shader
chưa có cache có thể làm chậm khung đầu khi mở một kiểu cảnh mới.
