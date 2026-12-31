# Map thành phố chính

Người dùng đã duyệt đưa bản đi bộ `octopath-original-city-view-v6` thành map
chính trong chat. Manifest được chuyển nguyên bản sang
`assets/data/octopath_city.json`; model/texture tiếp tục dùng thư viện runtime
đã có. Không cần file trong proposal, cache, .NET hay game Unreal để chạy.

`project.godot` mở `scenes/octopath_city.tscn`. Script `octopath_city.gd` tải
map qua `octopath_map.gd`, dùng chung loader với viewer để tránh hai cách đọc
transform/material khác nhau. Giao diện hiển thị tiến độ tải; chỉ tạo nhân
vật sau khi có dữ liệu va chạm và tìm được sàn dưới điểm xuất phát.

- 2.394 instance, 379 model riêng; 237 mesh kế thừa từ Blueprint đã phục hồi.
- Giữ hình học và transform của bản v6 đã duyệt; camera default Blueprint
  đổi sang hướng UE +X, tỉ lệ 16:9, góc/FOV cố định.
- WASD/mũi tên đi, Shift chạy, Ctrl lăn, Space nhảy, chuột trái chém, F rút
  hoặc tra kiếm; dùng lại nhân vật, máu, animation và điều khiển hiện có.
- R đặt về điểm xuất phát đã tìm trên sàn, hủy hành động và đặt camera ngay
  tại vị trí đó. Khi rơi xuống dưới giới hạn
  map, tự trở về điểm đứng ổn định gần nhất. Camera giữ độ cao mặt sàn khi
  nhảy, tránh giật theo từng frame nhảy.
- E khi chạm sàn ưu tiên cửa có ký hiệu E, sau đó là trò chuyện với cư dân gần nhất trong 2 m. Nhấn tiếp để đọc hoặc đóng, đi xa hơn 2,5 m cũng đóng hội thoại. Ngoài phạm vi tương tác, E không làm gì.
- Đi qua cổng quảng trường để tự động vào Đền Tro. Tại lối ra
  đền, E về thành phố chính và khôi phục điểm đứng đã lưu trước đó.

Scene Bình Minh cũ vẫn mở riêng được từ `scenes/city.tscn`; không ghi đè bố
cục hay các model `.glb` đang có thay đổi riêng. Bộ hình/proposal chưa duyệt
khác vẫn giữ nguyên.

## Giới hạn

Đây là bản game VANITAS dùng map đã duyệt, chưa phải bản sao hoàn chỉnh
Octopath. Va chạm hiện suy từ mesh hiển thị, chưa chuyển profile/hull Unreal;
71 component vẫn bị bỏ qua và 26 bề mặt thiếu shader được ẩn. Chưa có đủ
landscape, foliage instance, FX, NPC hoặc sublevel. New Delsta dùng WorldClock
với chu kỳ 8 phút. N chuyển buổi, P dừng hoặc tiếp tục đồng hồ. Ánh sáng,
sương và 15 đèn đường đổi theo giờ. Sáu nội thất có ánh sáng nền riêng.
Chưa có mua bán. Tự hồi vị trí giúp xử lý vùng rơi, không thay thế việc
chuyển đủ sàn và collision nguồn. Chưa xác nhận mọi ngõ và mép cầu thang.

## Sửa lỗi đi kèm và kiểm tra

Loader dùng chung bake góc xoay/scale vào đỉnh collision, đảo winding khi
model bị mirror; `StaticBody3D` không kế thừa scale âm hoặc không đều. Cache
shape phân biệt basis và các surface đang hiển thị. Mesh có một surface
chưa đọc được shader vẫn giữ collision của các surface hợp lệ còn lại.

Đã chạy editor import Godot thành công, mở scene khởi động trên NVIDIA và
chụp [ảnh game chính](screenshots/main-city/start.png). Đã dùng thao tác bàn
phím trên cửa sổ game để vào Đền Tro và trở lại thành phố mới; log ghi lại
hai lượt `CITY_READY`, không có lỗi script. Scene đền cũng mở được trong
Godot headless với project/autoload đầy đủ. Không thêm/chạy test tự động.
Chế độ `--check-only` riêng script `main.gd` thiếu autoload `WorldClock` của
project cũ, vì vậy kiểm chứng compile phần này bằng cách mở scene thật.

Review agy chỉ đọc đã trả về các phát hiện về HUD, điểm quay lại, ngưỡng
rơi và collision; CLI hết hạn 120 giây nên không coi là review hoàn chỉnh.
Các phát hiện áp dụng được đã được đối chiếu và sửa trong mã. Chưa kiểm
chứng mọi ngõ, cầu thang, mọi tỉ lệ cửa sổ hay xuất bản build đóng gói.

## Đi qua bậc thang

Nhân vật có thêm `max_step_height`, mặc định 0 để giữ cách di chuyển ở các
map cũ. New Delsta và viewer đi bộ bật mức 0,35 m, cùng `floor_snap_length`
0,35 m. Khi gặp mép đứng, dùng `CharacterBody3D.test_move()` kiểm tra lần
lượt khoảng trống phía trên, đường đi phía trước và mặt đáp dưới chân.
Chỉ nâng nhân vật lên khi độ cao hợp lệ và có mặt đứng được; không thay
mesh hình ảnh, tắt va chạm tường hoặc tăng lực nhảy.

Đầu capsule chạm mép bậc có thể tạo contact normal dốc hơn mặt bậc thật;
khi đó ray ngắn ngay qua mép kiểm tra lại pháp tuyến mặt bậc. Không nhận
mặt đứng hoặc collider quái làm sàn. Sau bước lên và khi vừa rời mặt sàn, dùng
`apply_floor_snap()` để bám các bậc trong tầm; không snap khi đang nhảy
hoặc đã ở trên không. Bước bị chặn ngang được trả về độ cao cũ để tránh
lặp nâng–hạ tại chỗ; tầm dò mép không vượt quãng di chuyển của tick.

Đã kiểm tra cú pháp GDScript, mở lại scene đền với project/autoload và điều
khiển bàn phím trực tiếp trong game. Đi bộ qua cầu thang lớn 15 bậc ở giữa
phố, lên sân cao độ khoảng 3,50 m và trở xuống đường thấp khoảng -0,30 m,
không bấm nhảy. Log quan sát vị trí/floor được giữ trong `.godot/`, không
commit công cụ chẩn đoán tạm và không thêm/chạy test tự động. Sau kiểm tra,
bổ sung snap khi đi xuống giữa các bậc để giảm thời gian lơ lửng ngắn.
Chưa rà từng cầu thang, góc chéo, mọi trần thấp hoặc vật cản trên toàn map.

## Giữ vận tốc qua gờ khi chạy

Khi chạy qua mặt đường dốc có gờ, lần kiểm tra va chạm đầu có thể chạm sàn
trước rồi mới tới mặt đứng. Bỏ qua toàn bộ bước bậc chỉ vì normal đầu tiên
đứng được khiến `move_and_slide()` chặn vận tốc ngang tại mặt đứng, sau đó
nhân vật phải tăng tốc lại. Trên tuyến quan sát x -19 đến -3 m, từng ghi
nhận vận tốc đang 7,5 m/s tụt về 0 rồi tăng lại từ 0,4 m/s.

Bước bậc hiện kiểm tra đủ đường lên–tới–xuống ngay cả khi hit đầu là sàn.
Khi toàn bộ đường đi hợp lệ, chốt cả quãng ngang và độ cao trong cùng tick,
refresh trạng thái sàn mà không đi ngang lần hai và giữ vận tốc mong muốn.
Không tăng độ cao cho phép, không bỏ kiểm tra tường/trần hoặc mặt đỡ.

Đã điều khiển giữ Shift chạy thực tế qua cùng đoạn đường và cầu thang; mẫu
sau sửa giữ khoảng 7,36–7,52 m/s, không còn các tick dưới 5 m/s ở đoạn này.
Kiểm tra cú pháp và mở scene đền thành công; không thêm/chạy test tự động.
Đây là sửa lỗi khựng vận tốc đã đo được, chưa phải bằng chứng xử lý hết rung
màn hình: người dùng vẫn phản hồi rung mạnh khi chạy. CSV chẩn đoán được giữ
trong `.godot/`, không commit.


## Vào nhà ở New Delsta

Từ điểm đầu, đi xuống rồi sang phải để tìm hai nhà dân cạnh nhà trọ.
Đứng trước dấu E và nhấn E khi HUD hiện tên nhà. Trong nhà, quay về
ngưỡng cửa rồi nhấn E để ra đúng chỗ cũ. Shift+R trong nhà đưa người chơi
ra phố khi bị kẹt. R vẫn về điểm xuất phát.

Sáu SwitchIndoorTriggerBP trong Twn_Cty_1_1_A_Art tham chiếu các nhóm
nội thất của map chính. DOORS dùng ID component của manifest hiện tại
và độ cao mặt sàn, cần đối chiếu lại nếu xuất lại map. Loader gom cả
các model con theo chuỗi parent. Khi đổi khu vực, Godot ẩn và ngừng xử lý
nhánh không dùng để tắt cả va chạm, giữ nguyên thành phố trong bộ nhớ.
Camera gần và ánh đèn trong nhà là cấu hình riêng của VANITAS.

### Cư dân trong nhà

Chín NPC dùng chung hội thoại với cư dân ngoài phố. Hai nhà dân có thợ dệt
và người chép sách. Nhà trọ có chủ trọ và lữ khách. Hai tiệm có người bán.
Quán rượu có chủ quán, nhân viên phục vụ và khách ngồi ở ghế 4504.

Khi đứng sát cửa, E đưa người chơi ra phố. Trong phòng, đến cách NPC tối đa
2,6 m để trò chuyện. Đi xa hơn 3,1 m sẽ đóng hội thoại. Chỉ cư dân trong khu
vực đang hiển thị mới nhận tương tác. NPC di chuyển trên đoạn ngắn, dừng khi
người chơi đến gần và quay đầu nếu gặp vật cản. Chưa có giao dịch hoặc thuê phòng.

### Lịch sinh hoạt

Giờ bắt đầu được tính vào ca, giờ kết thúc thuộc ca tiếp theo. NPC đổi
vị trí trực tiếp theo đồng hồ. Đang hội thoại thì lịch chờ đến khi đóng
lời thoại. P dừng giờ nhưng cư dân vẫn đi lại trên tuyến hiện tại.

| Cư dân | Ban ngày | Buổi tối |
| --- | --- | --- |
| Mira | Bán hoa 06–18 | Nhà trọ 18–23 |
| Tân | Phát thư 06–19 | Quán rượu 19–01 |
| Sóc | Ngoài phố 08–18 | Nhà bà Liên 18–21 |
| Ông thợ đồng hồ | Ngoài phố 09–20 | Nhà Duy 20–24 |
| Lính tuần thành | Quảng trường 06–20 | Phố dưới 20–06 |

Bà bán trà có mặt từ 06–17, thợ rèn từ 07–20, cô Mộc từ 06–21 và
Mai phục vụ từ 12–02. Cửa nhà vẫn mở khi chủ tiệm vắng mặt.
