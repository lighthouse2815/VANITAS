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

## Ba khu phố mới và nhà H01–H12

Đo bằng Godot 4.7.2, chế độ Compatibility trên GTX 1650 Max-Q, viewport
1920 × 1080, tắt VSync và giới hạn FPS. Các số sau là FPS trung bình
trong 3 giây sau 1,2 giây làm nóng ở mỗi vị trí. Trời quang dùng đồng hồ
dừng ở 16 giờ và 22 giờ. Lượt mưa lớn chạy đồng hồ chậm từ 22 giờ, chờ
mưa và mây đạt mức 0,85. Hai lượt khác nhau cả về hoạt động của gió
và thời tiết nên không dùng chênh lệch để suy ra chi phí riêng của mưa.

| Vị trí đứng | Ngày quang | Đêm quang | Đêm mưa lớn |
| --- | ---: | ---: | ---: |
| Điểm xuất phát | 168,2 | 159,0 | 157,4 |
| Phố dân cư H03 | 166,6 | 129,9 | 148,6 |
| Phố thợ H07 | 150,7 | 139,3 | 138,4 |
| Vườn cao H10 | 179,9 | 175,5 | 173,7 |
| Tầng trệt H12 | 330,6 | 332,0 | 329,2 |

### Kiểm tra di chuyển và va chạm

Dùng đầu vào di chuyển và hành động tương tác trong cảnh thành phố thật.
Đặt nhân vật ở đầu mỗi tuyến rồi đi cả hai chiều qua F–A, C–D (gồm
cầu thang nối phố cũ) và G–H. Kiểm tra riêng đường tiếp cận từng cửa,
vào nhà, đi tới điểm xuất hiện của cư dân và quay ra. Với H10–H12,
đi tới cầu thang, lên tầng, đi trong phòng rồi xuống và ra phố.

Quét lưới 20 cm bằng hình viên nang của nhân vật, bán kính 0,32 m,
cao 1,6 m, kiểm tra vùng nối với cửa ở 15 phòng. Đã dời điểm đứng
cạnh giường H04 và bố trí lại bàn, ghế, gỗ trong H09. Sau sửa, các
điểm sinh hoạt được kiểm tra đều có đường tới từ cửa. Đã điều khiển
nhân vật tới các vị trí vừa sửa và quay ra. Lưới chỉ kiểm tra khoảng
trống trên mặt sàn, chưa bao quát mọi góc lăn, nhảy hoặc tình huống có NPC mới.

Đặt cùng hình va chạm tại 4.795 điểm trên biên phố và 2.840 điểm trên
biên các phòng, cách nhau tối đa 20 cm. Cả 7.635 điểm đều có vật cản.
Các lượt kiểm tra vật lý dùng Godot headless với đầu vào điều khiển
theo kịch bản. Các lượt đo FPS dùng cửa sổ game có kết xuất GPU.

### Thời gian khung hình khi di chuyển

Đi bộ dưới mưa lớn ban đêm với hiệu ứng gió và thời gian hoạt động.
Mỗi tuyến bắt đầu sau 1,5 giây ổn định. Đo khoảng cách giữa hai khung
hình liên tiếp bằng đồng hồ đơn điệu. P99 là mốc mà 99% số khung hình
không vượt quá. Mẫu ngắn có thể dao động theo tải máy.

Hai lượt trước và hai lượt sau khi vẽ trước hai góc phố trong màn hình
tải. Mỗi ô ghi hai lượt theo thứ tự thời gian. Cấu hình góc nhìn khi
chơi và chất lượng bóng giữ nguyên. Bước này thêm hai khung hình kết
xuất khi tải, chưa đo riêng chi phí khởi động.

| Tuyến | FPS trước | FPS sau | P99 sau (ms) | Chậm nhất trước (ms) | Chậm nhất sau (ms) |
| --- | --- | --- | --- | --- | --- |
| Phố dân cư | 144,4 / 135,1 | 144,2 / 146,1 | 11,89 / 11,27 | 123,78 / 106,58 | 35,05 / 35,07 |
| Phố thợ | 159,4 / 157,7 | 157,4 / 157,2 | 10,88 / 10,63 | 53,86 / 55,11 | 13,82 / 13,67 |
| Vườn cao | 168,3 / 160,2 | 159,4 / 159,6 | 10,59 / 9,95 | 30,39 / 24,45 | 25,73 / 29,36 |

Mức cải thiện rõ nhất nằm ở các khung chậm khi mới vào phố dân cư
và tới cầu thang phố thợ. Vườn cao không có cải thiện rõ ràng.
Một khung hình ở lối F vẫn mất khoảng 35 ms. Kết quả chỉ đại diện cho
bản chạy trên máy này, chưa đo WebGL hoặc GPU tích hợp.

## Rà soát xử lý không có tác dụng khi cảnh bị ẩn

### Vật thể che camera

Trước đây, `octopath_city.gd` gộp vật thể che camera của New Delsta,
Outskirts và mọi khu phố đã tải vào cùng một danh sách. Khi cơ chế tránh
che nhân vật hoạt động, mỗi frame vẫn kiểm tra giao cắt với vật thể ở các
khu đang ẩn và gán lại `visible`, dù chúng không thể xuất hiện trên màn hình.
Chi phí này tăng theo số khu đã ghé qua.

Danh sách hiện được chia theo nhánh cảnh. Chỉ nhánh đang hiển thị mới được
kiểm tra; chỉ gán `visible` khi kết quả thay đổi. Giữ phép giao cắt và AABB
cũ cho khu đang chơi, không thay chất lượng hình ảnh hoặc va chạm.

Đã đọc diff, chạy `git diff --check`, import bằng Godot 4.7.2 headless và
mở game bằng launcher NVIDIA ở 1920 × 1080. Cảnh tải xong, log không có lỗi
script; các mẫu sau tải ghi 60 FPS với VSync. Đây chỉ là kiểm tra mở cảnh,
không phải số đo mức tăng FPS hoặc xác nhận mục tiêu 120 FPS. Chưa kiểm tra
trực tiếp chuỗi chuyển qua đủ ba khu rồi quay về. Không thêm/chạy test tự động.

### Vòng lặp hiệu ứng hạt

`imported_environment_particles.gd` trước đây đọc lại vị trí thế giới của
người chơi cho từng bộ phát đang xét, đồng thời tính căn bậc hai chỉ để so
khoảng cách với ngưỡng 55 m. Hiện lấy vị trí người chơi và cờ mưa độc một
lần trong mỗi frame, rồi so bình phương khoảng cách với `55 * 55`. Không
đổi ngưỡng, điều kiện thời tiết, số hạt hoặc cách bật/tắt bộ phát.

Vườn Cao có 209 bộ phát trong manifest; số lần đọc vị trí người chơi trong
hàm này giảm từ tối đa 209 xuống một lần/frame. Đây là giảm thao tác lặp,
chưa có số đo để quy đổi thành mức tăng FPS. Đã chạy kiểm tra cú pháp
GDScript, đọc diff và mở Vườn Cao bằng công cụ preview cục bộ hiện có ở
1280 × 720 trên NVIDIA. Log xác nhận `DISTRICT_READY id=3`, không có lỗi
script. Không thêm/chạy test tự động.

## Làm mượt cao độ camera và sprite trên bậc thang

Lượt sửa ngày 01/01/2027 tách cao độ camera khỏi phần bù bậc thang của
`Player/Model`. Trước đó camera lọc vị trí model ở tốc độ 6/s, sau khi
model đã được lọc ở 21/s và kẹp phần bù ở nửa chiều cao bước. Khi model
chạm giới hạn hoặc kết thúc lăn, thay đổi của animation đi vào cả camera.

Camera hiện lấy cao độ capsule khi chạm sàn, dùng giảm chấn tới hạn với
tốc độ 10/s và lưu vận tốc cao độ giữa các tick. Vẫn nội suy hai mẫu cao độ
khi render, bám X/Z theo vị trí render của người chơi, giữ pitch/FOV cũ và
không bám theo cú nhảy. Dịch chuyển/reset đặt lại cả mẫu trước và vận tốc.
Phần bù sprite được phép tới một chiều cao bước thay vì nửa bước; kết thúc
lăn giữ phần bù hiện tại để nó tiếp tục giảm dần. Không đổi collider, tốc độ,
độ cao bước tối đa, quét bậc hay miễn thương.

Đã import Godot 4.7.2 headless và điều khiển trực tiếp game trên NVIDIA:
chạy hai chiều cầu thang quảng trường, lăn lên thang, nhảy và nhấn R;
quan sát cả ban ngày và ban đêm mưa to. Lượt xác nhận cuối có viewport
1920 × 1080, VSync bật; log không có lỗi script. Công cụ quan sát tạm chỉ
ghi vị trí/thời gian và cung cấp phím đặt điểm bắt đầu, không tự chạy tuyến
hay chấm kết quả. Mã quan sát, CSV và ảnh ở `.godot/`, không commit.

Hai mẫu ngắn khi chạy lên đoạn x = 1–5 m, z khoảng 28 m ghi biến thiên
giữa các mẫu liên tiếp của độ dốc đường camera Y/X (RMS) từ 0,01050 xuống
0,00718, mỗi mẫu có 31 đoạn. Chỉ số này loại phần dao động do thời gian
khung hình và chỉ mô tả độ đều của đường camera tại đoạn đã đi, không phải
FPS hay tỷ lệ giảm rung toàn game. Lượt trước dùng viewport 1248 × 702,
lượt sau 1920 × 1080 nên không so FPS giữa hai lượt. Chưa nghiệm thu mọi
góc chéo, gờ hẹp, thiết bị hoặc cảnh chiến đấu. Không thêm/chạy test tự động.

## Chuẩn bị khu phố trước khi trả điều khiển

Màn tải hiện được vẽ trước khi bắt đầu dựng khu. Loader nhường một frame
khi phần model đã dùng ít nhất 8 ms, thay vì chờ đủ 100 model có chi phí
khác nhau; nhường thêm giữa terrain, decal, particle và sân mới. Đây là
ngân sách mềm: một model, texture hoặc bước dựng sân riêng vẫn có thể vượt
8 ms. Map khởi động được ẩn trong lúc dựng để tránh vẽ các phần chưa xong.

Sau khi chuyển khu, đồng bộ đèn và mặt đường ướt, giữ nhân vật bất động,
quét capsule xuống sàn rồi vẽ trước điểm đến và hai đầu cầu thang sau màn
tải. FOV rộng chỉ dùng trong bước này và được trả về trước khi mở điều
khiển. Khu đã tải chỉ chuẩn bị lại góc chơi hiện tại. Lần khởi động còn
chuẩn bị thêm cổng Vườn Cao; tải ô lưu khu phố không hiện thoáng New Delsta.

`PROCESS_MODE_DISABLED` mặc định loại body khỏi physics space. Nhân vật
được tạo ở thành phố hiện dùng `DISABLE_MODE_KEEP_ACTIVE`, nên script và
input vẫn dừng trong màn tải nhưng truy vấn va chạm còn khả dụng. Chờ hai
nhịp vật lý sau khi bật map đích rồi gọi `test_move` không thay đổi vị trí
để chuẩn bị lần tiếp xúc capsule/sàn. Tham khảo
[CollisionObject3D.disable_mode](https://docs.godotengine.org/en/4.7/classes/class_collisionobject3d.html#enum-collisionobject3d-disablemode).
Không đổi disable mode của map, phòng hoặc nhân vật ở scene khác.

Sân và cầu thang mới dùng chung hai vật liệu lát của Outskirts. Hai vật
liệu này được đăng ký vào `street_materials` của khu để độ ướt tiếp tục
thay đổi khi đang ở khu phố, thay vì giữ mức cũ tới lúc quay về New Delsta.
Nhãn phần trăm tải cũng giữ đúng tên khu đang nạp.

Đã import Godot 4.7.2 headless, review diff và điều khiển trực tiếp game
trên GTX 1650 Max-Q. Lượt Vườn Cao đầu tiên trong mưa to ban đêm ở viewport
1920 × 1080, VSync bật, rain/wetness = 0,85: bản chỉ vẽ trước còn một khung
khoảng 226 ms sau khi trả điều khiển; bản thêm chuẩn bị va chạm ghi trung
vị 16,67 ms và tối đa 24,52 ms trong 120 khung chơi đầu. Một khung khoảng
233 ms vẫn nằm trong màn tải. Đây là mẫu chẩn đoán ngắn trên một máy,
không phải bảo đảm 60 FPS hay giới hạn khựng cho mọi đường đi.

Đã kiểm tra vào khu, quay về và quay lại khu đã nạp, đi thử đoạn cầu thang
và quan sát cả trời khô lẫn mưa đêm. Còn chi phí tải lần đầu; hiệu ứng hoặc
trạng thái thời tiết chưa xuất hiện vẫn có thể cần biên dịch khi chơi.
Không thêm/chạy test tự động; công cụ quan sát, số liệu và ảnh chỉ nằm
trong `.godot/`.

## Điểm nối cầu thang Vườn Cao

Đã tái hiện việc chạy lên cầu rồi bị kéo lùi liên tục gần x = −99 m.
Đoạn nối cũ từ (−103, 8, 0) đến (−82,9, 14, 0) chạy dưới cầu đá nguồn:
nhân vật ở khoảng y = 9,21 m khi đi vào vùng bao nước cao 11,3 m, khiến
cơ chế an toàn trả về điểm trước đó. Mặt dưới cầu đá cũng chặn capsule ở
đoạn này. Nguyên nhân nằm ở điểm nối của đường đi.

Đo cao độ sàn nguồn xác nhận bậc thấp ở (−105, 10,3, 0), mặt cầu khoảng
12,05 m và chiếu nghỉ phía đông cao 14 m. Đoạn nối hiện đi từ sân tại
(−110, 8, 0) tới bậc thấp (−105, 10,3, 0), sau đó dùng cầu thang và cầu đá
nguồn. Bản đồ nhỏ, lối mở blocker và góc vẽ trước cùng đọc điểm nối này.
Cơ chế kiểm tra nước tiếp tục dùng điều kiện hiện có.

Đã import Godot headless và điều khiển game ở 1920 × 1080 trên NVIDIA:
chạy ban ngày từ x = −110 tới −82,06 m rồi quay xuống x = −110,62 m;
nhảy và lăn khi chạy lên dưới mưa đêm tới x = −85,18 m. Không tái hiện
việc bị kéo lùi trong các lượt này; log game và import không có lỗi script.
Chưa rà mọi góc chéo hoặc tình huống nhảy khỏi lan can. Không thêm/chạy
test tự động.
