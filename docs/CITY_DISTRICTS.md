# Ba khu phố trong VANITAS

Người dùng duyệt cả ba bản chuyển và xác nhận có giấy phép sử dụng tài nguyên
trong cuộc chat chính. Các manifest runtime nằm trong `assets/data/`, dùng
model và texture đã có tại `assets/octopath/`.

| Khu | Map nguồn | Instance | Nhà |
| --- | --- | ---: | --- |
| Phố Dân Cư | Canalbrine · Twn_Sea_1_1_A | 2.078 | H01–H05 |
| Phố Thợ | Clockbank Industrial District · Twn_Cty_2_1_B | 1.155 | H06–H09 |
| Vườn Cao | Timberain Castle Town Square · Twn_Fst_3_1_B | 1.652 | H10–H12 |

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
Tọa độ cửa được đối chiếu với SwitchIndoorTriggerBP trong các sublevel Art.
`DOORS` của `octopath_city.gd` tiếp tục giữ tọa độ nội thất cũ. Mặt tiền nguồn
thay cho các prefab nhà từng đặt trên ba dải đường mở rộng.

Mỗi khu được tải trong lần ghé đầu tiên qua loader `octopath_map.gd`.
Các khu cách xa nhau trong không gian scene; chỉ khu hiện tại hiển thị và
có va chạm. Nhân vật, HUD, lịch ngày đêm và trạng thái chơi dùng chung.
Clockbank dùng điểm xuất phát có sàn tại (96,15; 15,30; 49,95), gần điểm
player start nguồn chưa có mặt sàn trong bản chuyển.

## Giới hạn

Bản chuyển giữ phần hình học và vật liệu mà loader hiện đọc được. Canalbrine
còn 130 bề mặt bị ẩn, Clockbank 27, Timberain 26. Chưa đủ landscape, nước,
foliage instance, shader và các sublevel Unreal. Một số đoạn phố có khoảng
trống. Va chạm được dựng từ mesh hiển thị; nếu rơi, game đưa nhân vật về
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
