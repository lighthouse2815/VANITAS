# VANITAS · Hiện trạng và roadmap phát triển

Mốc rà soát `36b866b180` trên main. Phạm vi gồm mã game Godot, scene, shader, plugin, công cụ ngoại tuyến, bản web, tài liệu và mã kiểm tra có sẵn. Đánh giá tĩnh theo luồng gọi và dữ liệu. Chưa chơi nghiệm thu, đo FPS, xuất bản hay xác minh từng tài nguyên nhị phân. Các thay đổi mô hình và proposal cục bộ nằm ngoài mốc này.

**Đề xuất ưu tiên** hoàn thiện một hành trình có điểm kết thúc rõ từ New Delsta tới Làng Đèn, Hang Tro và quay về nhận Bùa Đèn. Tuyến này đã có đủ điều kiện, đối thủ và phần thưởng. Nó kiểm chứng được di chuyển, chiến đấu, nhật ký và lưu game mà không cần thêm bản đồ. Giữ Đền Tro là nhánh lặp riêng cho tới khi chốt thiết kế cốt truyện.

## Tiến độ sau rà soát

- **M0 đã chốt** ở `b4ab86e548`. Xem mục 6 để tra quy tắc và 15 điểm về.
- **M1 đã triển khai, chờ nghiệm thu A–C**. R1 ở `1a951fa602` lưu tinh linh và xóa ghim cũ. R2 ở `dc3a990e0d` giải thích mốc tua khi tải trong đền. R3 ở `09e2c2fe60` giữ HP qua cổng, đi nhanh, vào và ra đền, đồng thời báo lỗi nếu không về được thành phố. Tên hàm chuyển vùng hiện là travel_to_area.
- R4 đã đối chiếu 15 đường phục hồi trong mã, chưa tìm thấy điểm bị thiếu. Chưa đổi tọa độ. Godot 4.7.2 import thành công. Còn kiểm tra thủ công trên ô v1 cũ, hai ô khác nhau, từng điểm đứng và hai trường hợp tua ở C trước khi đóng M1. Các bảng rà soát bên dưới ghi hiện trạng tại mốc ban đầu.

## 1. Bản đồ hệ thống

Đường dẫn tệp GDScript trong bảng tính từ [scripts](../scripts/). **Đã nối** nghĩa là có luồng sử dụng từ game hoặc công cụ tương ứng, đủ cơ chế cho phạm vi ghi trong bảng. **Một phần** là còn thiếu một mắt xích cụ thể. **Tạm dừng** là lựa chọn có chủ ý. **Thiếu** nghĩa là chưa thấy triển khai trong phạm vi đã rà. Chỉ đánh dấu nghiệm thu sau khi có bằng chứng chạy thực tế.

| Hệ thống | Hiện trạng và bằng chứng | Phần còn lại hoặc giới hạn |
|---|---|---|
| Khởi động và điều hướng | Đã nối. [project.godot](../project.godot) mở octopath_city.tscn, nạp WorldClock và GameMenu. octopath_city.gd xử lý đường phố, cửa, phòng, cư dân, đối thoại, camera và hai lối ra | Chưa có luồng chọn chơi mới hoặc tiếp tục trước khi vào thành phố. F5 đã tải được từ menu trong game |
| Thế giới | Đã nối. octopath_map.gd dựng mô hình. silverwood.gd điều phối rừng, làng, hang và frontier.gd. save_slots.gd có 15 tên điểm lưu chia trên 3 scene | 13 tên dùng chung silverwood.tscn. Phòng con có thể dùng điểm về chung. Cần đối chiếu nơi xuất hiện sau tải |
| Di chuyển và chiến đấu | Đã nối. player.gd có combo, né, đỡ phản, thế kiếm, phép, tinh linh và Thiên Kiếm. enemy.gd xử lý đối thủ. sword_feedback.gd, player_health_hud.gd và field_fx.gd phản hồi đòn đánh | Cần đo độ khó với trang bị đầu và cuối tuyến. Đồng bộ mô tả phím với điều kiện dùng kỹ năng |
| Đền Tro | Đã nối. main.gd xử lý đài lửa và tua ngược. subaru.gd ghi nhớ cách đánh, hướng né và dùng thuốc | Một phần về tiến trình dài hạn. Chưa có điều kiện khép vòng được ghi bằng temple_completed. Xem R2 |
| Nhiệm vụ | Đã nối. silverwood.gd và game_menu.gd có Bùa Đèn, ba đèn ban đêm, mở đi nhanh, nhật ký và mục tiêu | Thiếu tuyến dẫn dắt xuyên vùng có kết chương xác định. Đề xuất dùng phần thưởng hiện có làm mốc demo |
| Phát triển nhân vật | Đã nối. player.gd giữ kinh nghiệm, tài năng, vàng, thuốc, trang bị. game_menu.gd có túi đồ, rèn, rune và bảng nhân vật | Dữ liệu chia giữa biến static và GameMenu.supplies. Cần thống nhất giá trị khi đổi ô và bắt đầu lại |
| Hội và đời sống | Đã nối. game_menu.gd có hạng F–S, việc săn và câu cá. frontier.gd có nhà, trang trí, Hải, câu cá, Lưỡi câu đôi và sự kiện đường đi | Kiểm tra chi phí, điều kiện mở và phần thưởng một lần khi rời vùng hoặc đổi ô |
| Boss và hầm | Đã nối. frontier.gd có Vua Triều, săn theo giờ và thời tiết. depths.gd có 10 tầng, bố cục theo seed, địch, rương và thưởng cuối | Cần nghiệm thu tiếp tục giữa tầng, sau mở rương và sau nhận thưởng cuối. Trận đang đánh không có cam kết lưu từng khung hình |
| Đồng hành | Tạm dừng. companions.gd còn mã, player.gd:274 ghi rõ đã tháo kết nối ở commit 85a4390709. Xem [thiết kế](DONGHANH.md) | Hoãn tới sau demo. Khi mở lại, đánh giá mã có sẵn và tác động đến sát thương, theo chân, chuyển phòng, lưu và tải |
| Giao diện và tùy chọn | Đã nối. game_menu.gd có F1, F2, F3, F5, bản đồ, ghim đích, nhật ký, chất lượng, rung và toàn màn hình | Một phần. Chưa thấy lưu bền các lựa chọn F2, giao diện đổi phím hoặc chỉnh âm lượng từng nhóm |
| Lưu và tải | Một phần. save_slots.gd đọc dữ liệu v1, kiểm tra phạm vi, bổ sung khóa cũ, ghi tệp tạm rồi đổi tên. game_menu.gd hiển thị 3 ô và xác nhận ghi đè | R1–R4 bên dưới. Chưa có quy trình chuyển phiên bản sau v1 |
| Hình ảnh và môi trường | Đã nối theo scene. world_clock.gd, city_atmosphere.gd, weather/, octopath_lightning_playback.gd, silverwood_ground.gdshader, field_fx.gd và camera | Đo riêng thành phố, rừng và đền. Đối chiếu [hiệu năng](PERFORMANCE.md) trước khi thay ánh sáng hoặc hiệu ứng |
| Thư viện và sản xuất asset | Đã nối ở editor. [plugin](../addons/vanitas_library/plugin.gd) tìm và xem trước. assets/library có 102 scene. tools/ có bộ nhập, dựng map, vật liệu, ánh sáng, âm thanh và video | Gallery, restoration, proposal và tài sản đã nhập có trạng thái riêng. Chỉ tính là dùng trong game khi scene hoặc loader thực sự tham chiếu |
| Nhánh cũ và bản web | Bình Minh ở city.tscn còn mã riêng. [Web Subaru](../web/subaru-boss/README.md) là bản đấu boss Canvas với game.js, arena_renderer.js và audio.js | Lấy Godot làm chuẩn đề xuất. Chỉ đồng bộ web khi có yêu cầu. Không nhân đôi công việc xây thành phố, cân bằng hoặc hệ thống lưu |
| Kiểm tra và phát hành | Một phần. [tests](../tests/) có architecture, smoke, combat và dodge. Ba bài gameplay mở main.tscn. tools/run_game.sh hỗ trợ chạy máy phát triển | Thiếu bằng chứng bao phủ từ scene khởi động qua các vùng. Chưa thấy export_presets.cfg và workflow GitHub được theo dõi. Chưa xác minh gói chạy độc lập |

## 2. Điểm dễ gây sửa lại

| ID | Bằng chứng tại mốc rà soát | Tác động và quyết định cần chốt |
|---|---|---|
| R1 | [player.gd](../scripts/player.gd#L76) giữ _spirit_active dạng static. [GameMenu](../scripts/game_menu.gd#L477) thêm spirit khi vào đền và chỉ gán lại nếu có khóa. [capture](../scripts/save_slots.gd#L156) của F5 bỏ qua khóa này | Tải ô B có thể giữ tinh linh của A trong cùng tiến trình. Đề xuất lưu boolean, kiểm tra kiểu và mặc định tắt với v1 cũ. So sánh tải nóng và khởi động lại |
| R2 | [main.gd](../scripts/main.gd#L49) dựng lại _entry khi thiếu. [Tải F5](../scripts/game_menu.gd#L447) xóa temple_entry. Khi boss chết, [luồng tua](../scripts/main.gd#L146) ghi trí nhớ rồi phục hồi _entry. restore_journey đặt temple_completed về false dù cờ thuộc QUEST_FLAGS | Sau tải trong đền, mốc phục hồi lấy từ lúc tải, có thể khác lúc bước qua cửa. Chốt mốc mong muốn và mô tả cho người chơi. Giữ trí nhớ Subaru qua vòng. Chưa dùng cờ này để khóa nội dung |
| R3 | [player.gd:288](../scripts/player.gd#L288) mặc định đầy máu khi thiếu health. [Đi nhanh](../scripts/game_menu.gd#L526) truyền máu, cổng thường ở octopath_city.gd:605 và silverwood.gd:839 đổi scene trực tiếp | Có thể hồi đầy khi đi bộ qua cổng. Chốt quy tắc hồi máu theo loại di chuyển trước cân bằng. Chiều rừng về thành phố cũng cần xử lý lỗi đổi scene như chiều đi |
| R4 | [checkpoint](../scripts/save_slots.gd#L27) suy ra vùng qua node Mouth, room_index và ngưỡng tọa độ. [silverwood.gd](../scripts/silverwood.gd#L173) và [frontier.gd](../scripts/frontier.gd#L231) phục hồi theo tên | Đổi bố cục hoặc đổi tên dễ đưa save cũ về sai nơi. Giữ khóa cũ, lập bảng tên → scene → điểm về cho đủ 15 mục trước khi mở vùng |
| R5 | [GameMenu](../scripts/game_menu.gd#L28) khai báo supplies. [Slots.read](../scripts/save_slots.gd#L39) mặc định khóa thiếu bằng 0 rồi kiểm tra giới hạn. Luật thưởng nằm cả ở frontier.gd và depths.gd | Khi thêm vật phẩm, bậc hoặc tầng phải cập nhật cả mặc định, giới hạn và nơi nhận thưởng. Tách lỗi đọc save khỏi ô trống trong báo cáo nghiệm thu |

## 3. Roadmap theo phụ thuộc

Mục tiêu đề xuất là bản demo Godot trên máy tính. Các mốc dưới đây là kế hoạch, chưa phải thay đổi gameplay đã áp dụng. Thứ tự dựa trên rủi ro mất tiến độ. Mỗi mã công việc là một phạm vi review và commit riêng khi có thay đổi.

| Mốc | Phụ thuộc | Công việc theo thứ tự | Điều kiện đóng mốc |
|---|---|---|---|
| M0 · P0 · Chốt hành vi | Mốc source trên | 0.1 Ghi bảng 15 điểm về từ AREAS và nơi spawn. 0.2 Chốt máu, tinh linh, giờ, đồ tiêu hao, ký ức và cờ theo từng kiểu chuyển. 0.3 Chốt Bùa Đèn làm đích demo hoặc ghi quyết định khác | Mỗi trạng thái có nơi quản lý, giá trị mới, giá trị khi tải v1, khi qua cổng và khi tua. Không còn quyết định ngầm ở R1–R4 |
| M1 · P0 · Bảo toàn tiến trình | M0 | 1.1 Xử lý R1 trong capture/read/restore. 1.2 Áp dụng quy tắc vào đền và tải giữa trận của R2. 1.3 Đồng bộ cổng và lỗi di chuyển R3. 1.4 Sửa sai lệch điểm về R4 nếu tái hiện được | Hoàn thành A–C bên dưới. Tải được v1 cũ, không lẫn ô, không kẹt điều khiển, không tự nhân đồ hoặc mất ký ức ngoài quy tắc |
| M2 · P1 · Hoàn thiện tuyến demo | M1 | 2.1 Dẫn từ thành phố tới bà lão bằng ghim và nhật ký hiện có. 2.2 Đối chiếu rương, lính xương, Chúa Tro và nhận thưởng theo nhiều thứ tự. 2.3 Hiển thị hoàn thành và hướng đi tiếp qua lantern_rewarded | Phần Bùa Đèn của D đạt. Người chơi mới đi hết tuyến bằng gợi ý trong game. Bùa cộng 15 HP tối đa đúng một lần sau tải. Không phụ thuộc chiến thắng vĩnh viễn ở đền |
| M3 · P1 · Khép các nhánh đã có | M1, M2 | 3.1 Ba đèn và đi nhanh. 3.2 Hội, cảng, Hải, nhà và boss thời tiết. 3.3 Hầm Vọng và rương. 3.4 Ghi số liệu vàng, thuốc, thời gian hạ boss rồi mới chỉnh giá và sát thương | D–F đạt. Có bảng thưởng một lần và thưởng lặp, nhật ký khớp điều kiện thực tế. Ghi riêng nhánh chưa đạt để giới hạn phạm vi demo |
| M4 · P1 · Trải nghiệm đầu và cuối phiên | M1, M2 | 4.1 Thêm Chơi mới và Tiếp tục dùng Slots.read cùng cơ chế tải F5. 4.2 Khởi tạo lại biến static, GameMenu và WorldClock cho phiên mới. 4.3 Lưu lựa chọn F2 riêng với tiến trình | Chơi mới không ghi đè ô cũ. Chọn đúng ô sau mở lại. Ô lỗi có thông báo. Cài đặt tồn tại qua lần chạy tiếp theo |
| M5 · P1 · Đóng gói | Kiểm kê từ M0, chốt sau M3 và M4 | 5.1 Liệt kê tài nguyên thực dùng, nguồn và quyền phân phối. 5.2 Lập preset cho nền tảng đã chọn, rà loader động, loại proposal và gallery không dùng. 5.3 Đo tải, RAM, FPS và thời gian khung hình trên máy mục tiêu | Bản xuất mở được trên máy sạch, không cần tools hoặc Downloads, hoàn tất A–F. Ghi cấu hình máy, độ phân giải và kết quả. Chỉ phát hành khi đủ quyền cho nội dung đi kèm |
| M6 · P2 · Mở rộng | M5 và quyết định phạm vi tiếp theo | Chọn một trong các hướng đồng hành, kết chương Đền Tro hoặc vùng mới. Với đồng hành, đọc lại commit tắt và kiểm tra xung đột nhập liệu trước khi nối. Với vùng mới, bổ sung bảng điểm về trước | Có mục tiêu người chơi, phần tái sử dụng, tác động save và điều kiện kết thúc riêng cho nhánh đã chọn |

M4 có thể làm song song với M3 sau khi chốt phần dùng chung trong game_menu.gd. Không giao hai thay đổi đồng thời trên cùng hàm. Chưa cần viết lại player.gd, field_fx.gd hoặc chia toàn bộ GameMenu. Khi hai nơi cùng tính một điều kiện và đã có sai lệch, sửa tại nơi quản lý điều kiện đó trước.

## 4. Phiếu nghiệm thu thủ công dự kiến

Chưa chạy các kịch bản này. Dùng hồ sơ chơi riêng, giữ nguyên ô thật. Khi thực hiện ghi commit, đường đi, trạng thái trước và sau, kết quả, ảnh hoặc log nếu lỗi.

| Mã | Thao tác | Quan sát bắt buộc |
|---|---|---|
| A | Lưu hai ô khác tinh linh, máu, vàng, thuốc, thế và trang bị. Tải A → B → A rồi mở lại game. Đọc bản v1 cũ và ô lỗi trên hồ sơ riêng | Đối chiếu từng trường với M0. Ô lỗi không thay đổi phiên đang chơi |
| B | Đi bộ hai chiều qua cổng khi mất máu, đi nhanh sau mở khóa, lưu và tải tại từng tên trong AREAS | Đúng vùng, đứng trên sàn, đi ra được, máu đúng quy tắc. Ghi riêng các phòng dùng chung điểm về |
| C | Vào đền, dùng thuốc, đánh Subaru rồi tua. Lặp lại sau F5 trong đền, thử rời đền bình thường | So sánh thuốc, máu, đài lửa, cửa trở về, quyền điều khiển và phản ứng theo trí nhớ |
| D | Nhận Bùa Đèn, nói chuyện lại, tải lại. Thắp ba đèn trước và sau mốc 18h, 6h rồi về Dạ Lâm | Thưởng không trùng, chỉ dẫn và mở đi nhanh khớp giai đoạn |
| E | Giao việc hội, câu cá, gọi Vua Triều, nhận quà Hải, mua nhà, săn trong đêm và mưa. Rời vùng rồi tải | Đối chiếu hạng, cá, vàng, nhà, cờ boss, số lần thưởng và ghim bản đồ |
| F | Lưu giữa tầng hầm sau hạ một địch, sau mở rương và sau tầng 10 | Bố cục, số địch, rương, phần thưởng và trạng thái lượt mới khớp dữ liệu |

## 5. Quy tắc giữ roadmap đồng bộ

- Trước mỗi hạng mục, tìm scene đang chạy, nơi thay đổi trạng thái, nơi đọc dữ liệu và tài liệu liên quan. Nếu đã có luồng, ghi phần thiếu cụ thể vào mã công việc đó.
- Một nhiệm vụ dùng chung điều kiện cho tương tác, nhật ký và phần thưởng. Một vùng mới cần cập nhật điểm đến, checkpoint, bản đồ và lối về trong cùng phạm vi review.
- Tìm trong plugin và assets/library trước khi nhập lại asset. Kiểm tra cả đường dẫn tải động. Giữ nguồn, proposal và tài nguyên runtime tách biệt.
- Khi đóng mốc, cập nhật dòng tương ứng với commit và kết quả nghiệm thu. Nếu chưa kiểm tra được, ghi rõ phần còn mở. Chỉ thêm hoặc chạy kiểm tra tự động khi được yêu cầu.

## 6. M0 · Quy tắc đã chốt cho M1

Chọn Bùa Đèn làm đích demo dự kiến. Giữ định dạng v1 và quy tắc Return by Death trong README. Mốc tua khi tải F5 trong đền là lúc tải, nên thuốc đã dùng trước lúc lưu vẫn bị trừ. Chỉ giữ ảnh tua trong RAM. Không dùng temple_completed để trao thưởng.

| Nguồn | Phiên mới và v1 | Đi bộ, đi nhanh và ra đền bình thường | Khi Subaru gục |
|---|---|---|---|
| Player | Đầy HP, 36 vàng, 3 thuốc, Liệt Hỏa, chưa có trang bị, kinh nghiệm hay tài năng. Tải theo ô, giới hạn HP theo chỉ số đã phục hồi. Thiếu spirit thì tắt | Giữ HP, tinh linh và tiến trình. Dựng lại hiệu ứng chiến đấu theo scene | Phục hồi trạng thái tại mốc vào đền |
| GameMenu | Cờ nhiệm vụ tắt, đường khóa, supplies bằng 0. Đọc các khóa v1 theo Slots.read, bổ sung mặc định cho khóa cũ còn thiếu | Giữ tiến trình, ghim đường chỉ thuộc vùng hiện tại | Phục hồi cờ và vật phẩm tại mốc, giữ ký ức trận vừa đánh |
| WorldClock | 16h, giờ chạy. Tải hour và paused từ ô | Tiếp tục đồng hồ | Trả về giờ và chế độ tại mốc |
| Đền Tro | Đài tắt khi vào mới, tải theo altar. Ký ức mặc định trống hoặc theo ô | Đài và trận đấu được dựng lại khi vào lại | Về cửa đền, không cộng thưởng thắng boss |

### 15 điểm về F5

Đối chiếu tĩnh từ Slots.AREAS, checkpoint, scene và hàm visit/enter. Tọa độ ghi theo (x, z). New Delsta tìm mặt sàn theo bản đồ. Trong silverwood, phòng làng dùng chung điểm về ngoài trời. Đi từ đền về thành phố dùng cửa đền riêng.

| Khóa v1 | Scene | Điểm về |
|---|---|---|
| New Delsta | octopath_city | map.data.spawn, cả khi lưu trong nhà |
| Đền Tro | main | (0, 10.8) |
| Rừng Bạc | silverwood | (-24, 3) |
| Làng Đèn | silverwood | (12, 3) |
| Hang Tro | silverwood | Mouth lùi 1 theo z, (90, 6) |
| Cảng Lam | silverwood | (321, 3) |
| Đỉnh Tuyết | silverwood | (251, 3) |
| Cồn Hổ Phách | silverwood | (391, 3) |
| Thành Cổ | silverwood | (461, 3) |
| Nhà ven biển | silverwood | (540, 1.6), cần sở hữu nhà |
| Quán Sóng | silverwood | (590, 1.6) |
| Thư viện | silverwood | (640, 1.6) |
| Lâu đài | silverwood | (690, 1.6) |
| Địa đạo | silverwood | (740, 1.6) |
| Hầm Vọng | silverwood | (803, 0), dựng lại theo tầng và seed |

Đủ 15 đường phục hồi trong mã. Chưa xác nhận va chạm, khả năng đi ra hay độ an toàn khi quái ở gần. Giữ tên khóa và bố cục hiện tại.
