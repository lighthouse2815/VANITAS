# Ba khu phố trong VANITAS

Người dùng duyệt cả ba bản chuyển và xác nhận có giấy phép sử dụng tài nguyên
trong cuộc chat chính. Các manifest runtime nằm trong `assets/data/`, dùng
model và texture đã có tại `assets/octopath/`.

| Khu | Map nguồn | Instance nguồn | Nhà |
| --- | --- | ---: | --- |
| Phố Dân Cư | Canalbrine · Twn_Sea_1_1_A | 2.140 | H01–H05 |
| Phố Thợ | Clockbank Industrial District · Twn_Cty_2_1_B | 1.219 | H06–H09 |
| Vườn Cao | Timberain Castle Town Square · Twn_Fst_3_1_B | 1.694 | H10–H12 |

## Đi tới các khu

Chạy `./tools/run_game.sh`. Ở New Delsta, mở **M**, nhấn **Tab** để chọn khu,
nhấn **1** ghim lối vào rồi đi tới biển tên và nhấn **E**. Ba điểm chuyển khu
nằm ở đầu đường dân cư, nhánh tây cầu thang và đường lên sân phía đông.
Trong khu, điểm vào có biển **E · Trở về New Delsta**. Nhấn E để quay lại
đúng vị trí trước khi chuyển khu trong phiên chơi hiện tại. Bản đồ M hiển thị các nhà của khu hiện tại.

Nhấn **E** trước cửa H01–H12 để vào nội thất đã có. Nhấn E tại cửa để ra.
Trong H10–H12, nhấn E ở cầu thang để lên tầng hai rồi E ở cửa trên để xuống.
R trở về điểm xuất phát của khu. Lưu F5 ghi thêm `city_district`; khi tải,
nhân vật xuất hiện tại lối vào khu đã lưu. Ô lưu cũ mặc định về New Delsta.

## Tổ chức runtime

`city_districts.gd` giữ các điểm chuyển khu, điểm xuất phát và ngưỡng cửa.
H01–H12 có mặt tiền riêng trong các sân mới, ngưỡng cửa bám mặt tiền.
`DOORS` của `octopath_city.gd` tiếp tục giữ tọa độ nội thất cũ. Các nhà ngoài phố
tái sử dụng model đã có; map nguồn làm cảnh quan và nối tiếp đường đi.

Mỗi khu được tải trong lần ghé đầu tiên qua loader `octopath_map.gd`.
Các khu cách xa nhau trong không gian scene; chỉ khu hiện tại hiển thị và
có va chạm. Nhân vật, HUD, lịch ngày đêm và trạng thái chơi dùng chung.
Điểm xuất phát hiện ở sân mới của từng khu. Clockbank đặt trên nền sân
8,5 m; player start nguồn (98,15; 16,4922; 47,95) vẫn nằm trong phần phố gốc.

## Giới hạn

Ba manifest hiện không còn bề mặt bị ẩn do thiếu vật liệu. Đã chuyển đủ
2.381 cụm cỏ/đá có dữ liệu. Các bản chuyển đã có terrain, nước và hiệu ứng
môi trường được mô tả bên dưới. Decal, particle và các sublevel Unreal
đang được hoàn tất trong lượt tiếp theo. Va chạm công trình lấy từ
mesh hiển thị, địa hình dùng heightmap gốc. Nếu rơi, game đưa nhân vật về
điểm an toàn gần nhất. Chưa rà hết mọi tuyến đi bộ hoặc xác nhận hiệu năng
trên thiết bị khác.


## Kiểm tra tích hợp

Đã chạy editor import Godot, mở scene thật trên NVIDIA và quan sát nhân vật
đứng trên sàn tại cả ba điểm vào. Đã dùng bàn phím kiểm tra chuyển khu về
New Delsta, vào/ra H01 và H07, vào H10–H12, lên/xuống tầng hai H10, cùng
sơ đồ M. Dữ liệu capture ghi nhận đúng mã khu trong mỗi lần kiểm tra.
Đường dẫn model/texture của cả ba manifest đều tồn tại và đã được theo dõi
trong Git. Không thêm hoặc chạy bộ test tự động.

Review độc lập bằng agy ở chế độ chỉ đọc hết thời hạn 120 giây và chưa trả
về kết quả. Chưa kiểm chứng mọi cửa bằng thao tác đi bộ xuyên suốt từ đầu
khu, tải lại một ô lưu trên đĩa hoặc mọi tuyến phố.


## Địa hình và vật liệu nền

Đã chuyển đủ 159 LandscapeComponent được lưu trong ba file map, gồm 60
ở Canalbrine, 53 ở Clockbank và 46 ở Timberain. Bộ chuyển giải mã hai kênh
R/G của heightmap, bỏ hàng/cột trùng ở ranh subsection và giữ transform
nguồn. Cao độ tối thiểu/tối đa của từng mảnh được đối chiếu với CachedLocalBox
trước khi xuất. Bốn lớp cỏ, đường, vách đá và đất dùng texture cùng weightmap
nguồn. Các phần mesh dùng họ vật liệu Landscape Parts đã có màu nền hợp lệ.

Runtime dùng scene nhị phân trong `assets/models/districts/`, có LOD tạo
bằng ImporterMesh và HeightMapShape3D cho va chạm. Builder đọc PNG nguồn
ngoại tuyến, bản chơi dùng trực tiếp mesh và collision đã đóng gói.

Tạo proposal mới bằng `tools/prepare_octopath_map.py --environment`, rồi
chạy `tools/build_octopath_landscapes.gd` với `environment-plan.json`.
Đã import và render chế độ đi bộ cả ba map sau khi thêm địa hình, tìm thấy
sàn ngay dưới player start nguồn của Clockbank. Không chạy test tự động.

Cách chia component và độ chính xác cao độ theo [tài liệu Landscape của Epic](https://dev.epicgames.com/documentation/unreal-engine/landscape-technical-guide-in-unreal-engine).
Khoảng cách ô và scale đồng đều của collision theo [HeightMapShape3D](https://docs.godotengine.org/en/stable/classes/class_heightmapshape3d.html).

## Nước, ánh sáng và hiệu ứng môi trường

Mặt nước Ocean của Canalbrine dùng lại shader dòng nước đã có, với gợn
normal cuộn, vân sáng và atlas màu phản chiếu. Nước có vị trí và hình học
từ nguồn và nhận ánh sáng ngày đêm của WorldClock. Collider đi bộ bám
theo địa hình và công trình. Đây là bản shader tương ứng trong Godot.

Bổ sung 31 spline nước ở Clockbank và 14 spline thác ở Timberain.
`imported_water_spline.gd` dùng Curve3D với hai điểm và hai tiếp tuyến nguồn
để uốn mesh. UV giữ từ mesh, thác Cascade D đảo chiều cuộn theo UV nguồn
để dòng đi xuống. Các kênh vertex riêng của shader Unreal được bỏ trong
bản nước Godot vì shader mới dùng UV0 và normal đã tính lại.

Đã khôi phục 87 mặt phẳng hiệu ứng, gồm 52 tại Canalbrine, 26 tại Clockbank
và 9 tại Timberain. Lửa dùng atlas nguồn 8 cột × 4 hàng và PlayRate của
material. Tia nắng dùng mask nguồn cùng shader light shafts hiện có.
Đèn dùng 69 vị trí, màu và bán kính nguồn; cường độ được quy đổi cho Godot.
Lửa, tia nắng và nước thay đổi độ sáng theo ngày đêm. Hiệu ứng dùng blend,
màu lửa và độ sáng của bản Godot, chưa chuyển toàn bộ graph/dither Unreal.

Đã render lại chế độ đi bộ của cả ba map, xem gần thác Timberain và mở
Phố Dân Cư trong scene chơi để quan sát ngày đêm. Không có lỗi script hoặc
shader ở các lượt render cuối. Không thêm/chạy test tự động. Chưa đối chiếu
từng particle, decal hoặc đo hiệu năng trên nhiều thiết bị.

## Rà soát bố cục và đường đi

Khôi phục thêm 25 spline cảnh vật bị bỏ sót: 5 dây đèn và một đoạn cầu dẫn
nước ở Canalbrine, 5 cầu thang tại Clockbank và 14 dải hoa ở Timberain.
Bộ chuyển đọc cả EnumValue của thuộc tính Byte và giá trị StartPos mặc định.
Các dây và hoa không tạo collider; cầu thang có collider từ mesh đã uốn.
Một bề mặt cầu dẫn nước vẫn thiếu vật liệu (Canalbrine còn 8 bề mặt ẩn).

Camera có giới hạn riêng cho từng khu. Công trình mới tải được đăng ký vào
xử lý vật cản che nhân vật. Ngưỡng cửa kiểm tra cả cao độ và phía tiếp cận,
tránh tương tác từ mặt sau tường. Khi xuống dưới mặt nước hoặc ra ngoài
phạm vi khu, nhân vật trở lại điểm an toàn thay vì đi trên đáy kênh.

Đã import Godot, kiểm tra cú pháp Python, render dây đèn và mở scene chơi
Clockbank với nhân vật đứng trên sàn. Không chạy test tự động. Chưa rà toàn
bộ tuyến đường trong các map nguồn.

Mặt nước của ba khu đã giảm phát sáng vân nước và có biến thiên màu trên
không gian thế giới, tránh các mảng ngọc lam đồng màu. Thác nhập từ spline
không làm mờ hai cạnh UV của từng mảnh nữa; vân dòng chảy liên tục theo vị
trí, giảm bọt ở môi thác để bỏ dải răng trắng lặp. Các material cũ giữ giá trị
mặc định. Đã render lại chi tiết thác Timberain, không có lỗi shader.


## Bố cục H01–H12 sau rà soát

- Phố Dân Cư: năm mặt tiền nhà quanh sân giếng, ghế nghỉ, bồn hoa, lan can
  và đèn. Nền cùng collider được hạ cục bộ dưới sân để không nhô xuyên mặt lát.
- Phố Thợ: bốn mặt tiền riêng, có đe/lò rèn, khung cửi/guồng sợi, bàn dược và
  bàn mộc/chồng gỗ. Nhà máy nguồn nằm phía sau khu xưởng nhỏ.
- Vườn Cao: ba dinh thự hai tầng riêng, mỗi nhà có vườn, đèn và khoảng sân
  trước cửa. H10–H12 giữ nội thất và cầu thang tầng hai hiện có.

Ba sân có cầu thang nối với lan can sang phố nguồn, độ chênh mỗi bậc dưới
0,22 m để phù hợp cơ chế bước và bám sàn hiện có. Cửa đóng dùng đúng ô đầu
của atlas 2 × 2 thay vì hiển thị cả bốn trạng thái. Biển tên có giới hạn hiển
thị; lời nhắc E nằm trên HUD khi tới sát cửa. M và minimap vẽ sân, đường nối
và dấu nhà từ cùng dữ liệu khu.

Tái sử dụng model, vật liệu, helper lát nền/lan can và nội thất trong dự án,
không thêm dependency hay ảnh mới. Đã dùng bàn phím đi tới H03 từ lối vào,
vào/ra đủ H01–H12, lên/xuống tầng hai H10–H12 và đi qua lối nối Phố Thợ,
Vườn Cao. Điểm nối Phố Dân Cư được đối chiếu cao độ trên địa hình nguồn.
Các phím dời nhanh trong launcher tạm chỉ dùng để tiếp cận ngưỡng cửa khi
kiểm tra, không nằm trong runtime. Chưa đi bộ toàn bộ mọi ngõ trong phố nguồn.

Ảnh chụp runtime ban ngày sau sửa: [Phố Dân Cư](screenshots/district-polish/pho-dan-cu.png),
[Phố Thợ](screenshots/district-polish/pho-tho.png), [Vườn Cao](screenshots/district-polish/vuon-cao.png).
Editor import cuối không có lỗi GDScript/shader. Không viết hoặc chạy test tự động.


## Hoàn tất vật liệu và foliage

Đã khôi phục tám bề mặt dùng vật liệu Black thật của nguồn: kiểm tra shader
MSM_Unlit và hằng màu bằng UAssetAPI trước khi dựng material Godot. Bề mặt
cầu dẫn nước dùng đúng texture nền trong material nguồn. Hai mặt phẳng phụ
trợ mang WorldGrid dùng vật liệu đá/đất đã có của chính khu, bỏ ô cờ editor.
Không vô hiệu hóa cơ chế phát hiện placeholder của loader.

Foliage đọc 11 nhóm có dữ liệu (865 + 860 + 656 instance); hai nhóm trống ở
Clockbank được giữ là trống. Bộ chuyển đối chiếu header, số instance, ma trận
affine, giá trị hữu hạn và AABB hợp nhất với BuiltInstanceBounds nguồn trước
khi xuất. MultiMesh hiển thị cỏ/đá, giữ override vật liệu từng nhóm, không
thêm collider cho cỏ trang trí. Không có vị trí rải ngẫu nhiên thay nguồn.

Đã render cả ba map: hidden_surfaces = 0, không có lỗi GDScript/shader;
editor import và Python py_compile thành công. Không chạy test tự động.
