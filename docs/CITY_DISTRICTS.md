# Ba khu phố trong VANITAS

Người dùng đã duyệt ba map và các phần bổ sung trong cuộc chat chính, xác
nhận có giấy phép sử dụng tài nguyên cục bộ. Runtime dùng manifest trong
`assets/data/` và thư viện model/texture đã có tại `assets/octopath/`.

| Khu | Map nguồn | Model | Terrain | Foliage | Decal | Khối chặn |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Phố Dân Cư · H01–H05 | Canalbrine · Twn_Sea_1_1_A | 2.201 | 60 | 865 | 62 | 90 |
| Phố Thợ · H06–H09 | Clockbank Industrial · Twn_Cty_2_1_B | 1.230 | 53 | 860 | 35 | 55 |
| Vườn Cao · H10–H12 | Timberain Castle Town Square · Twn_Fst_3_1_B | 1.697 | 46 | 656 | 122 | 46 |

Số model bao gồm lớp Art và spline đã chuyển; foliage là số instance riêng.
Cả ba map có `hidden_surfaces = 0`.

## Chơi và lưu

Chạy `./tools/run_game.sh`. Ở New Delsta, mở **M**, nhấn **Tab** chọn khu,
nhấn **1** ghim lối vào rồi tới biển tên và nhấn **E**. Ba điểm chuyển khu
nằm ở đầu đường dân cư, nhánh tây cầu thang và đường lên sân phía đông.
Trong khu, biển **E · Trở về New Delsta** đưa nhân vật về điểm vừa rời đi.
Bản đồ M và minimap hiển thị sân, lối nối và nhà của khu hiện tại.

Nhấn **E** trước H01–H12 để vào nội thất; nhấn E tại cửa để ra.
H10–H12 có cầu thang lên tầng hai và cửa xuống. **R** về điểm xuất phát khu.
**F5** lưu `city_district`; tải lại tiếp tục tại lối vào khu, theo cơ chế
checkpoint hiện có. Sau khi tải, lối về New Delsta trỏ đúng cổng của khu
đã lưu. Trang F5 và từng ô lưu hiển thị tên khu cụ thể. Ô lưu cũ không có
trường này mặc định về New Delsta.

## Bố cục và đường đi

- Phố Dân Cư: năm mặt tiền quanh sân giếng, ghế nghỉ, bồn hoa, lan can và đèn.
- Phố Thợ: bốn xưởng với đe/lò rèn, khung cửi/guồng sợi, bàn dược và bàn mộc.
- Vườn Cao: ba dinh thự có nội thất hai tầng, vườn và sân trước cửa riêng.

Các sân nối sang phố nguồn bằng cầu thang có lan can, mỗi bậc dưới 0,22 m.
Mặt va chạm dốc liên tục nằm dưới các bậc nhìn thấy, tránh capsule mắc mép
bậc khi đi từ dưới lên; treads không chồng thêm collider lên mặt dốc.
Địa hình được hạ cục bộ dưới mặt lát mới. Các khối chặn nguồn giao sân/lối nối
được mở tại cao độ đi bộ để không cắt ngang tuyến mới. Va chạm công trình,
sàn sân, lan can và ranh ngoài vẫn được giữ. Ngưỡng cửa xét cao độ và phía
tiếp cận; cửa atlas 2 × 2 hiển thị đúng trạng thái đóng.

Camera có giới hạn riêng từng khu và xử lý công trình che nhân vật.
Khi rơi xuống nước hoặc ra khỏi phạm vi khu, nhân vật về điểm an toàn.
Khu được tải khi ghé đầu tiên, giữ lại và ngừng xử lý khi rời đi.
Nhân vật, HUD, lịch ngày đêm, nội thất và trạng thái chơi dùng chung.

## Terrain, vật liệu và foliage

Đã chuyển đủ 159 LandscapeComponent. Bộ chuyển giải mã hai kênh R/G của
heightmap, bỏ hàng/cột trùng ở ranh subsection, giữ transform và đối chiếu
cao độ với CachedLocalBox nguồn. Bốn lớp cỏ, đường, vách đá và đất dùng
texture/weightmap nguồn. Scene nhị phân tại `assets/models/districts/` có
LOD từ ImporterMesh và va chạm HeightMapShape3D.

Tám bề mặt Black dùng hằng màu unlit thật, đã kiểm tra bằng UAssetAPI.
Cầu dẫn nước dùng texture nền nguồn. Hai mặt phẳng hỗ trợ mang WorldGrid
editor dùng vật liệu đá/đất của chính khu. Loader vẫn phát hiện placeholder.

Foliage có 11 nhóm chứa dữ liệu; hai nhóm trống ở Clockbank giữ là trống.
Bộ chuyển kiểm tra header, số instance, ma trận affine, giá trị hữu hạn và
AABB hợp nhất với BuiltInstanceBounds trước khi xuất. MultiMesh giữ vị trí
và override vật liệu nguồn, không thêm collider cho cỏ trang trí.
Khi ghép sân mới, runtime bỏ những instance cỏ/đá giao mặt lát tại cao độ
đi bộ để không có bụi cỏ mọc xuyên sân; manifest nguồn vẫn giữ đủ dữ liệu.

## Nước, ánh sáng, Art và hiệu ứng

Nước Ocean ở Canalbrine dùng hình học/vị trí nguồn và shader Godot với normal
cuộn, atlas phản chiếu, biến thiên màu thế giới và ánh sáng WorldClock.
Đã chuyển 31 spline nước Clockbank, 14 spline thác Timberain. Curve3D giữ
hai điểm/tiếp tuyến, UV nguồn; chiều cuộn thác đi xuống và vân chảy liên tục
qua các đoạn, không còn dải bọt trắng lặp ở môi thác.

25 spline cảnh vật gồm năm dây đèn, một cầu dẫn nước, năm cầu thang và
14 dải hoa đã được dựng lại. Chỉ cầu thang có collider từ mesh đã uốn.
87 mặt phẳng hiệu ứng dùng atlas lửa, mask tia nắng và tham số material nguồn.

Lớp Art bổ sung 75 model: bến/cano, thuyền, cơ cấu hải đăng, đèn, dây và
cửa/cổng. Cổng nhà máy dùng biến thể mở để giữ đường đi, không chồng thêm
biến thể đóng thuộc sự kiện gốc. Tổng 83 đèn giữ vị trí, màu, bán kính nguồn;
cường độ được quy đổi cho Godot.

219 decal giữ transform, kích thước và texture nguồn. Godot Compatibility
không hỗ trợ node Decal, nên shader chiếu lên scene depth và loại mặt ngoài
khối. Bóng cây dùng độ tối của ảnh, không vẽ nền trắng; decal ngày/đêm theo
WorldClock. Hai vật liệu bóng hằng được chuyển thành bóng mềm trong Godot.

104 ParticleSystemComponent được chuyển thành 254 emitter từ LOD đầu:
lá mesh, chim, bụi, lửa, tia sáng và hiệu ứng mưa. CPUParticles3D dùng texture/
mesh, tuổi thọ, tốc độ sinh, hộp/trụ phát, vận tốc, gia tốc, atlas, màu/alpha
và đường cong kích thước nguồn. Shader bỏ nền đen của lửa, giữ silhouette
chim và bổ sung chuyển động cánh. Emitter xa hơn 55 m ngừng phát; chỉ đổi
`emitting` khi trạng thái đổi để tránh khởi động lại preprocess mỗi frame.
Mưa thường đi theo thời tiết VANITAS; mưa độc điều kiện gốc chỉ phát khi
map bật metadata `poison_rain`.

191 BrushComponent dùng các convex hull nguồn, không thay bằng hộp bao.
402 transform nội bộ của hull trong ba map đều là identity; transform
component được áp vào từng đỉnh trước khi tạo ConvexPolygonShape3D.
Dữ liệu danh sách có tên trùng được giữ đầy đủ khi giải mã metadata.

Đây là bản chuyển hoạt động trong Godot: shader graph/dither, Cascade Orbit
và chuyển động xoay mesh nhiều trục của Unreal không được chạy nguyên dạng.
Sublevel GD chứa tuyến NPC/cờ sự kiện của game nguồn; gameplay và âm thanh
đường phố/thời tiết tiếp tục dùng hệ VANITAS. Không nhập cốt truyện gốc.

## Công cụ và đối chiếu

`tools/prepare_octopath_map.py --environment` chuẩn bị manifest, scene component
và kế hoạch terrain; `tools/build_octopath_landscapes.gd` xuất scene terrain.
`tools/complete_octopath_environment.py` ghép Art/Coll/decal/particle;
`tools/octopath_environment_particles.py` đọc tham số Cascade.

Công cụ hoàn tất đọc các proposal nền `{khu}-all-components-v1` và
`{khu}-all-components-art-v1` do prepare tạo từ `.umap` chính và `_Art.umap`.
Cần truyền `--content-dir`, `--export-dir`, `--output` (proposal mới).
Landscape scene lấy từ manifest runtime; mỗi lượt ghép bắt đầu từ proposal
nền, tránh cộng lặp lớp Art. Thiếu texture/mesh/hull sẽ dừng với lỗi.
Bộ chuyển ngoại tuyến cần UAssetAPI/.NET; chơi game không cần chúng.

Đã import editor Godot 4.7.2, kiểm tra cú pháp Python và render cả ba map
trên NVIDIA ở Compatibility. Không còn lỗi script/shader trong lượt cuối.
Đã dùng bàn phím vào/ra H01–H12, lên/xuống tầng hai H10–H12, mở bản đồ và
đi các lối nối. Các phím dời nhanh để tiếp cận điểm kiểm tra chỉ có trong
launcher tạm, không nằm trong runtime. Không viết hoặc chạy test tự động.
Chưa đo hiệu năng trên máy khác hoặc đi bộ qua mọi ngõ của map nguồn.

Ảnh runtime: [Phố Dân Cư](screenshots/district-polish/pho-dan-cu.png),
[Phố Thợ](screenshots/district-polish/pho-tho.png),
[Vườn Cao](screenshots/district-polish/vuon-cao.png).

Tham chiếu kỹ thuật: [Landscape của Epic](https://dev.epicgames.com/documentation/unreal-engine/landscape-technical-guide-in-unreal-engine),
[HeightMapShape3D](https://docs.godotengine.org/en/4.7/classes/class_heightmapshape3d.html),
[giới hạn Decal trong Compatibility](https://docs.godotengine.org/en/4.7/tutorials/3d/using_decals.html).

## Kiểm tra lưu/tải cuối

Đã dùng GameMenu thật ghi ô lưu vào tệp ConfigFile, tải lại scene, rồi nhấn E
trở về đúng cổng New Delsta cho cả ba khu. Thao tác dùng XDG_DATA_HOME tạm
riêng, không ghi đè ô lưu cá nhân. Nhân vật đứng trên sàn khi tải lại và
sau khi về cổng. Save đọc từ đĩa giữ đúng city_district, area và vàng.
Validation từ chối city_district khác 0 nếu area không phải New Delsta;
các ô lưu version 1 thiếu trường này vẫn nhận mặc định 0.

Thông báo tải khu thất bại được giữ trên HUD bốn giây, không bị dòng trạng
thái thường ghi đè ở frame kế tiếp. Review lưu/tải bằng agy đã trả kết quả
ở chế độ chỉ đọc; các phát hiện về cổng trở về và tên ô lưu đã được sửa.
Không viết/chạy test tự động. Sau khi tải và ổn định shader, các lượt quan
sát ở Phố Thợ/Vườn Cao đạt khoảng 60 FPS trên GTX 1650 Max-Q ở 1280 × 720;
đây là số quan sát tại máy này, không phải benchmark trên nhiều thiết bị.
