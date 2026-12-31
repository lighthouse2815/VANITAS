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

## Chuyển động và nhịp camera

Bật physics interpolation có sẵn của Godot, giữ nhịp vật lý 60 Hz và toàn bộ
vận tốc/va chạm/chiến đấu hiện có. Camera thành phố và đền lấy vị trí
`get_global_transform_interpolated()` trong `_process`, còn CameraRig tắt
nội suy tự động để không bị nội suy hai lần. Tham khảo
[Godot manual camera interpolation](https://docs.godotengine.org/en/4.7/tutorials/physics/interpolation/advanced_physics_interpolation.html).

Đặt lại bộ đệm nội suy khi spawn, R, ngã khỏi map, hồi sinh hoặc trở về từ
đền để tránh kéo vệt hình từ vị trí cũ. Đèn và trường không khí cập nhật
mỗi frame nên tắt nội suy vật lý ở riêng hai nhánh này.

Đã import dự án, mở game thật bằng launcher trên NVIDIA, đi thử ngắn và
nhấn R ở thành phố; đã tải riêng scene đền. Log không có lỗi script/nội suy.
Game đang focus hiển thị khoảng 60 FPS với VSync ở 1920 × 1080. Đây là kiểm
tra runtime ngắn; chưa rà mọi khu vực và tình huống chiến đấu/hồi sinh.
Không thêm hoặc chạy bộ test tự động.

## Camera và texture của New Delsta

New Delsta cập nhật camera mỗi frame trong `_process`, lấy vị trí thế giới
đã nội suy của nhân vật bằng `get_global_transform_interpolated()`. Camera
tắt nội suy tự động và bám trực tiếp X/Z, bỏ lớp lerp bám trễ ngang. Độ cao
mặt sàn vẫn được lọc trong physics sau khi nhân vật di chuyển; giữ cả mẫu
trước và sau rồi nội suy cùng alpha khi render để tránh nhảy theo tick.
Reset cả hai mẫu khi spawn/R/hồi vị trí; giữ nguyên pitch/FOV và tách nhảy.
Theo [hướng dẫn camera Godot 4.7](https://docs.godotengine.org/en/4.7/tutorials/physics/interpolation/advanced_physics_interpolation.html).
Rig ở thành phố cũ/đền không thay đổi trong lượt sửa này.

Texture albedo của thư viện nguồn hiện tắt mipmap trong thiết lập import.
Loader map tạo chuỗi mip bằng `Image.generate_mipmaps()` và cache texture,
material trong bộ nhớ; dùng nearest với mipmap và anisotropic cho hình học
3D để giảm nhấp nháy khi nhìn đường/nhà ở xa hoặc ở góc xiên. Không sửa PNG,
không áp bộ lọc này lên sprite nhân vật hay HUD; không thêm dependency.

Đã kiểm tra cú pháp hai script, mở map bằng launcher NVIDIA và đọc log
`--print-fps`: mẫu ngắn sau tải ghi khoảng 59–61 FPS với VSync. Không coi
đây là benchmark toàn map hoặc bằng chứng không còn giật ở mọi vị trí.
Không thêm/chạy test tự động.


### Dao động camera theo độ cao chân

Phản hồi tiếp theo xác nhận cả khung cảnh còn rung, không chỉ texture. Lượt
chẩn đoán ghi vị trí nhân vật, camera physics/render và thời điểm từng frame
trong khi điều khiển trực tiếp. Ngưỡng 4 cm trước đó gán cứng cao độ chân
vào target, biến va chạm chi tiết/bậc thành các xung dọc của toàn camera.
Cơ chế bước bậc cũng có thể nâng khi bị chặn ngang rồi snap xuống ở tick
tiếp theo. FPS trung bình 60 không chứng minh chuyển động đã hết rung.

Đã bỏ ngưỡng gán cứng, lọc cao độ mặt sàn liên tục với tốc độ riêng 3/s
trước lớp bám camera; giữ nguyên pitch/FOV và không cập nhật theo cú nhảy.
Bước bậc bị chặn ngang được trả về độ cao cũ; không cộng thêm khoảng nâng
`safe_margin`, không snap khi đã rời mép, và tầm snap không vượt chiều cao
bước. Tia dò mép không vượt quãng di chuyển trong tick, chỉ nhận mặt đỡ
tĩnh hợp lệ.

Quan sát ngắn ở đoạn đường x từ -19 đến -3 m, cùng tuyến đi bộ tiến thẳng:
vận tốc Y camera suy từ transform render/engine delta trước sửa có khoảng
-0,28 đến +0,82 m/s; sau sửa khoảng +0,21 đến +0,62 m/s, không còn đổi chiều
Y trong đoạn mẫu đang lên dốc. Đây là số liệu chẩn đoán từ hai lượt điều
khiển tay, không phải benchmark hoặc test tự động. Dữ liệu CSV và công cụ
quan sát tạm chỉ nằm trong `.godot/`. Đã đi lên rồi xuống cầu thang lớn sau
thay đổi; chưa xác nhận mọi góc chéo, vật cản hoặc cảm nhận rung trên mọi
thiết bị.


Sau khi đối chiếu đoạn ghi cửa sổ game 60 fps và thử bộ lọc linear, người
dùng xác nhận đổi bộ lọc không cải thiện rung; thay đổi thử đã được trả về.
Camera bám theo frame được người dùng xác nhận đỡ hơn, nhưng vẫn còn rung,
đặc biệt khi chạy nhanh. Vì vậy phần này chưa được coi là đã xử lý hết lỗi.
Chỉ dùng chuyển động thực tế để đánh giá, không kết luận từ FPS trung bình.
Video và công cụ quan sát tạm nằm trong `.godot/`, không commit chúng.
