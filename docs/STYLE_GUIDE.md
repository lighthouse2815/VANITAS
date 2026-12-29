# Định hướng hình ảnh VANITAS theo Ash of Light

Tài liệu này ghi lại quan sát từ bốn clip của Ash of Light và hướng đề xuất
cho VANITAS. Các thông số thử nghiệm bên dưới là lựa chọn cho dự án, không
phải thông số nội bộ đã xác minh của game tham khảo.

## Nguồn đã xem

Bổ sung: đã xem đủ 18 ảnh trong ZIP người dùng gửi ngày 30/12/2026, gồm
thành phố chiều/tối, sân nhà thờ nhiều góc và rừng/thác. Xem
[danh mục ảnh, phân tích vật liệu và thứ tự áp dụng](REFERENCE_STUDY_2026-12-30.md).
Bộ sân nhà thờ đã được duyệt và tích hợp; xem
[cảnh, đường nối và nguồn dựng lại](CATHEDRAL_COURT_PROPOSAL.md).
Các thông số camera hiện tại vẫn là cấu hình của VANITAS.

| Nguồn | Thời lượng | Phạm vi xem |
| --- | --- | --- |
| [Reel boss do người dùng gửi](https://www.facebook.com/reel/29641499205513095/) | 02:50.57 | 11 mẫu xuyên suốt clip; xem dày hơn đoạn 00:00–00:06 và 01:50–01:56, mỗi giây một khung hình |
| [Clip giao chiến ngoài trời của Ash of Light](https://www.facebook.com/reel/28951492924522230/) | 00:31.47 | 10 mẫu từ đầu đến cuối, cách nhau khoảng 3.33 giây; có đồng cỏ và vùng đất cát |
| [Video thành phố người dùng gửi](https://www.facebook.com/share/v/1AbxNKKWB4/) | 01:42.47 | 9 mẫu 00:00–01:40, cách nhau 12,5 giây; phố, chợ, nhà thờ, cầu/kênh và thay đổi ánh sáng |
| [Video di chuyển người dùng gửi](https://www.facebook.com/share/v/1A2cgHPyck/) | 01:05.43 | 10 mẫu xuyên clip; xem dày 4 fps ở 00:00–00:04, 00:05–00:07, 00:12–00:14, 00:24.5–00:26.5, 00:32.5–00:34.5 và 00:39–00:41 |

Clip thứ hai được tìm qua [bài giới thiệu gameplay của Thisisgame](https://thisisgamesea.com/game/mobile-game/ai-assisted-pixel-art-rpg-ash-of-light-reveals-new-gameplay/).
Đây là đối chiếu bốn video của cùng game, không phải khảo sát nhiều game khác.
Đã xem các khung hình từ video thực tế bằng Video Understanding; phần âm thanh
không nằm trong đánh giá này. Việc lấy mẫu không đủ để đo chính xác timing
đòn đánh, tốc độ animation hoặc độ trễ camera.

Lượt đối chiếu cảnh vật bổ sung dùng các bản video chỉ có hình đã lưu từ
bốn nguồn trên: 11 mẫu thành phố cách 10 giây, 10 mẫu giao chiến ngoài trời
cách khoảng 3,33 giây, 11 mẫu boss cách khoảng 16,67 giây và 7 mẫu di chuyển
cách 10 giây. Các khung hình được mở trực tiếp bằng Video Understanding.
Đây là xem lại bốn clip đã có; chưa truy cập được danh sách reel mới nhất
trong tab Reels của kênh Facebook.

## Ngôn ngữ hình ảnh cần theo

**Nhân vật pixel kiểu JRPG trong không gian 3D có chiều sâu, vật liệu giàu
chi tiết và ánh sáng theo bối cảnh.**

Cảnh đền dùng đá xanh xám, bóng lạnh và lửa vàng cam. Clip ngoài trời dùng
cỏ xanh, đất nâu hoặc cát vàng, với ánh sáng ban ngày. Vì vậy, nền tảng của
style là cách kết hợp sprite, cảnh và ánh sáng; tông tối là lựa chọn của
khu vực đền trong VANITAS.

## Đối chiếu ảnh sân nhà thờ người dùng gửi

Ảnh tĩnh gửi ngày 30/12/2026 cho thấy nhà thờ phía sau, nhân vật ở giữa sân,
lan can bán nguyệt, hệ trụ đá cao phía dưới và thác bên phải. Các nhận định
dưới đây dựa trên ảnh này; không xác minh được pipeline nội bộ của game.

| Thành phần | Đọc từ hình ảnh | Cách áp dụng cho VANITAS |
| --- | --- | --- |
| Tổng thể | Phong cách HD-2D/2.5D: nhân vật pixel rõ trên nền kiến trúc có chiều sâu, ánh sáng và bóng liên tục | Giữ sprite trong thế giới 3D, kết hợp bằng tỷ lệ, ánh sáng và bảng màu |
| Cảnh vật | Nhà thờ, bậc, lan can, mặt sân và móng có mặt trên/mặt bên, phối cảnh và che khuất nhất quán; rất có khả năng là mesh 3D | Dựng silhouette và các lớp khối thật; không chỉ dán ảnh mặt tiền lên một mặt phẳng |
| Nhân vật | Viền tối dạng bậc pixel, màu chia mảng, ít chi tiết thể tích hơn cảnh; có dấu hiệu là sprite 2D đặt trong cảnh 3D | Dùng AnimatedSprite3D billboard đang có; từ một ảnh chưa thể phân biệt chắc sprite vẽ tay hay render sẵn từ 3D |
| Camera | Gần chính diện mặt tiền, nhìn xuống vừa phải, mặt đứng chiếm ưu thế; độ thu nhỏ theo chiều sâu khá nhẹ | Dùng phối cảnh FOV hẹp và yaw 0°, tránh xoay chéo làm bố cục thành góc nhìn chéo hai mặt nhà; chưa xác định chắc trực giao hay phối cảnh từ ảnh |
| Ánh sáng | Sắc vàng hồng trên đá sáng, vùng khuất chuyển tím xanh; bóng kéo dài theo một hướng trên sân | Nắng xiên thấp làm nguồn chính, ambient lạnh nhẹ để vùng râm còn chi tiết; đèn phố là điểm sáng phụ |
| Bóng | Cây và cột đèn có bóng dài; bóng nền còn đọc được mạch đá, vùng sát tiếp xúc tối hơn | Bóng DirectionalLight3D cho cảnh; giữ bóng nhân vật theo nguồn sáng và bóng tiếp xúc dưới chân; không thể xác định kỹ thuật bóng của ảnh gốc |
| Nhà và lan can | Gothic fantasy cách điệu, đá vôi sáng, cửa vòm nhọn, khung cửa sâu, chân/đầu cột và gờ nhiều lớp | Chi tiết lớn bằng mesh, chi tiết nhỏ bằng texture/normal; vật liệu nhám, màu biến thiên nhẹ, bề mặt tránh bóng như nhựa |
| Sân lát | Phiến đá chữ nhật dài, mạch so le, màu be hồng/xám ấm; cạnh mòn và chênh màu nhẹ giữa các viên | Texture lát sàn riêng, đúng tỷ lệ viên đá; không dùng cùng mật độ gạch như tường hoặc rải nhiễu đều khắp mặt sân |
| Vách đá, núi | Ảnh thấy rõ vách dựng dưới sân, khối đá chia tầng và mảng rêu/cỏ; không thấy đủ để kết luận cách dựng toàn bộ núi xa | Mesh vách đá có mặt gãy lớn, màu nâu xám và xanh rêu; cảnh xa có thể dùng mesh giản lược hoặc ảnh nền tùy góc nhìn |
| Cây và nước | Cây có silhouette thon, tán chia cụm; thác thành dải mềm và mờ hơn kiến trúc | Cây có thể là mesh hoặc các mặt phẳng ghép; nước có thể dùng shader/mặt phẳng. Một ảnh không xác nhận cấu trúc asset |
| Hậu kỳ | Tổng thể mềm, xa nhạt/mờ hơn gần, có điểm sáng nhỏ và viền tối nhẹ | Có thể đạt bằng sương, bloom nhẹ, grading sáng ấm/bóng lạnh và làm mềm theo chiều sâu; chưa thể khẳng định DOF, SSAO, GI hay bộ lọc cụ thể |

Điểm quyết định chiều sâu của ảnh là **sân nằm trên hệ móng và trụ cao**,
không chỉ góc máy. Lan can ở tiền cảnh, nhân vật ở trung cảnh và mặt tiền
nhà thờ ở hậu cảnh tạo ba lớp rõ. Móng, vách đá và thác mở tiếp không gian
xuống dưới, khiến sân có cảm giác nằm trong một vùng cảnh rộng.

### Cấu hình camera đã áp dụng

- Thành phố: pitch từ -35° sang **-25°**, yaw từ -35° sang **0°**;
  khoảng cách 32,5 m, FOV dọc hiện tại **18°** để nhìn rõ sprite.
- Đền Tro: pitch từ -38° sang **-25°**, yaw **0°**;
  khoảng cách 21 m, FOV dọc hiện tại **24°**.
- Giữ zoom chuột 16–38°, bám mượt và giới hạn camera hiện tại. Script dựng
  thành phố được cập nhật cùng scene để dựng lại vẫn giữ góc mới.

Đây là thông số chọn cho VANITAS để tiến gần bố cục ảnh, không phải số đo
camera gốc. Camera thấp hơn sẽ làm vật thể tiền cảnh che nhiều hơn; cần
tiếp tục xem khi đi sát nhà, cây và lan can. Đã render đối chiếu quảng trường,
sân nhà thờ và lối vào đền, chưa kiểm tra toàn bộ đường đi hoặc mọi mức zoom.
Thay đổi này chỉ chỉnh góc nhìn; chưa đổi asset, vật liệu, ánh sáng hoặc
cao độ địa hình để sao chép toàn bộ cảm giác của ảnh.

## Tiêu chí đồng nhất và thẩm mỹ

Ưu tiên sự phù hợp giữa nhân vật, cảnh vật và ánh sáng khi đánh giá bản mẫu.
Mỗi góc cảnh cần có tuyến đi và điểm nhấn rõ, tỷ lệ kiến trúc hợp với nhân vật,
và thứ bậc chi tiết từ silhouette lớn tới vật liệu rồi mới tới đạo cụ nhỏ.

- Nhân vật giữ nét pixel và thiết kế riêng; nền 3D cách điệu có nhịp chi tiết
  vừa phải để hình dáng hiệp sĩ vẫn rõ ở khoảng cách chơi thực tế.
- Dùng một bảng màu có chủ đích cho từng khu vực. Bảng màu thử cho thành phố:
  đá kem, vữa đất nhạt, mái xanh đá phiến, gỗ nâu sẫm, cây xanh rêu, nắng
  hổ phách và điểm nhấn đỏ rượu; kiểm tra khi đặt cạnh sprite hiện có.
- Vật liệu có độ mòn và biến thể vừa đủ; giữ kích thước mạch đá, ngói và gỗ
  hợp tỷ lệ công trình. Phân bố chi tiết theo điểm nhìn của camera.
- Ánh sáng thống nhất giữa nhân vật và môi trường; bóng xanh xám còn chi tiết,
  vùng nắng ấm có điểm nhấn, chân nhân vật và lối đi đọc rõ.
- Cây, nhà, đèn và lan can có cùng mức độ cách điệu. Đánh giá cả khung hình
  ở góc máy gameplay trước khi tăng chi tiết từng model hoặc thêm hậu kỳ.

Concept hình ảnh dùng để đánh giá hướng phối hợp các thành phần này. Chất
lượng của bản dựng runtime cần được xem lại trong Godot sau khi tài nguyên
đã được duyệt và tích hợp.

## Quan sát và cách áp dụng

| Thành phần | Quan sát trong video | Hướng cho VANITAS |
| --- | --- | --- |
| Không gian | 00:00–00:06 của reel gốc: nhân vật đi qua lối vào để tới sàn tròn; cảnh tiếp nối khi camera di chuyển | Dựng lối vào và phòng liên tục, kéo cảnh ra ngoài mép khung hình; hạn chế nhìn thấy cạnh ngoài của khối sàn |
| Camera | Các mẫu 00:00–00:06 cho thấy camera bám chuyển động, giữ hướng nhìn khá ổn định; đấu trường có khoảng trống để đọc vị trí boss | Thử camera gần trục chính của căn phòng, giữ hướng và bám người chơi; kiểm tra cả di chuyển và bố cục khi đứng gần tường |
| Tỷ lệ khung hình | Reel boss dành nhiều diện tích cho đấu trường; clip ngoài trời là các cảnh giao chiến cận hơn | Cần cấu hình khung hình theo mục đích. Không lấy độ phóng của clip cận cảnh làm chuẩn duy nhất cho phòng boss |
| Kiến trúc | Khoảng 00:16–00:33: cột lớn có nhiều lớp, phù điêu, bậc thềm, chậu lửa và nến; giữa sàn vẫn có vùng trống | Tập trung chi tiết ở biên và hậu cảnh; tạo một điểm nhấn kiến trúc rõ ở cuối phòng |
| Vật liệu | Sàn đền là các phiến đá lớn và đường ghép không đều; tường, cột và trang trí có nhịp chi tiết khác nhau | Tách vật liệu sàn, tường và cột; thay đổi kích thước mạch đá, độ mòn và màu, thay vì phủ một loại đá lên mọi bề mặt |
| Nhân vật | Sprite chibi có viền tối, mặt/tóc hoặc trang phục dễ phân biệt; 00:13–00:17 của clip ngoài trời cho thấy các hướng nhìn khác nhau | Giữ silhouette rõ, chân bám sàn, pixel nhất quán giữa các frame và hướng; nhân vật VANITAS vẫn có thiết kế riêng |
| Ánh sáng | 00:16 của reel boss: biên phòng ấm, tâm sàn lạnh hơn; clip ngoài trời có bóng đổ rõ và màu sáng hơn | Dùng màu sáng phân vùng không gian, giữ người chơi đủ rõ trên cả sàn tối và vùng sáng |
| Lửa | Các chậu lửa có lõi sáng và hình lửa vươn lên, tạo điểm nhấn quanh phòng | Thay cảm giác các hạt cầu đang nổi bằng silhouette lửa có đầu nhọn, lõi sáng và rìa mờ |
| Phản hồi chiến đấu | 00:03–00:10 của clip ngoài trời có cung chém, tia chạm và số sát thương; 01:55 của reel boss có flash trắng khi trúng đòn | Khi làm combat, ưu tiên hướng chém, điểm va chạm và thời điểm phản hồi rõ; giữ hiệu ứng ngắn và phân biệt được với nền |
| Quy mô boss | 01:23 và 01:56 của reel gốc có nhiều kiếm và bóng đổ rất lớn so với nhân vật | Dành khoảng trống trong khung hình cho mối nguy lớn; dùng tỷ lệ và bóng đổ để tạo cảm giác uy lực |
| Độ mềm hình ảnh | Một số khung hình có mép cảnh mềm hơn vùng giao chiến, đặc biệt ở clip ngoài trời | Ưu tiên đọc silhouette và điểm va chạm; chỉ thêm làm mờ hoặc tối viền sau khi bố cục ổn |
| HUD | Reel gốc có thông tin đội ở góc trái, thanh boss ở trên, ô kỹ năng phía dưới và bản đồ nhỏ ở góc phải | Giữ vùng giao chiến thoáng; chỉ thêm thành phần HUD khi cơ chế tương ứng đã có |

## Dáng chạy và chuyển hướng

Clip di chuyển cho thấy nhân vật đổi hướng gọn ở 00:00–00:03, tóc/trang phục
chuyển động theo bước, camera giữ góc nhìn và bám theo. 00:32–00:34 thấy nhân
vật di chuyển khỏi vùng cảnh báo của boss; chưa xác nhận động tác lăn hoặc
bất tử từ các mẫu đó, cũng chưa xác định phím điều khiển hay thông số vật lý.

VANITAS dùng bộ sprite đi bộ và chạy tám hướng cho cùng hiệp sĩ. Bốn hướng
chéo có hình nhìn trước/sau riêng; bộ chạy có sải chân rộng, pha co chân,
thân nghiêng và áo choàng bay. Bộ hình bốn hướng cũ được giữ lại và bổ sung
hai sheet đi/chạy chéo. Giữ Shift chuyển sang chạy; đổi hướng hoặc chuyển
đi/chạy giữ pha bước. Thả phím giữ hướng cuối; ngắm chém và bắt đầu lăn cũng
chọn hình từ tám hướng theo góc trên màn hình. Nhịp animation
bám chuyển động thực sau va chạm và ngừng khi bị chặn; nhân vật hãm nhanh hơn
khi thả phím hoặc quay đầu. Đây là lựa chọn của dự án, không phải thông số
đo từ clip. Các bộ hình bổ sung được tạo bằng imagegen với sprite VANITAS làm
tham chiếu; chưa xác nhận số hướng sprite hay bộ phím của game tham khảo.

## Thành phố và ánh sáng ngày đêm

Video thành phố mở rộng bảng màu ngoài khu đền: tường vữa sáng, khung gỗ tối,
mái xanh và đường đá. Các mẫu 00:00 và 00:12.5 cho thấy dãy nhà, quầy chợ,
đài nước và cầu qua kênh; 00:25–00:50 có nhà thờ lớn và quảng trường.
Ở 01:02.5 màu sáng ấm hơn; 01:15 và 01:40 có nền xanh đêm, cửa sổ và đèn vàng.
Đây là các cảnh được lấy mẫu, chưa đủ để xác nhận clip mô phỏng một chu kỳ
ngày đêm liên tục hay cách game gốc tính ánh sáng.

Bản thành phố của VANITAS áp dụng những điểm đó bằng model Blender riêng:
quảng trường giữa, chợ hai bên, hai cầu nối bờ kênh và nhà thờ làm điểm đến
ở phía bắc. Cửa nhà thờ nối tới khu đền đang có. Các dãy nhà dùng lại ba
biến thể model, cây và đèn dùng chung tài nguyên.

Chu kỳ của VANITAS dài 480 giây, bắt đầu lúc 16:00; nắng và ánh trăng dùng
DirectionalLight3D, cửa sổ dùng vật liệu phát sáng và cột đèn dùng OmniLight3D.
Ánh sáng nền giữ nhân vật đọc được trong bóng râm; mái xanh và đường đá có
vật liệu nhám để hạn chế chói trưa. Bầu trời và sương đổi màu theo giờ.
N chuyển nhanh giữa các buổi, P dừng đồng hồ để xem bố cục. Khu đền vẫn giữ
ánh lửa và bóng lạnh riêng, đồng hồ thế giới tiếp tục chạy khi ở trong đó.

Thành phố hiện là khu đi lại có va chạm, chưa có người dân, mua bán hoặc
nội thất nhà ở. Độ chi tiết kiến trúc và trang trí còn thấp hơn clip tham khảo.

## Đối chiếu chi tiết cảnh vật

Các mốc bên dưới thuộc video tương ứng trong bảng nguồn, không dùng chung
một trục thời gian. Quan sát mô tả hình ảnh; cột đề xuất là hướng phát triển
cho VANITAS, chưa phải thay đổi đã triển khai.

| Thành phần | Bằng chứng đã xem | Hướng cho VANITAS |
| --- | --- | --- |
| Cao độ và chiều sâu thành phố | Clip thành phố 00:30 có cầu hẹp nối các vách đá cao; 00:40–01:00 có sân nhà thờ bán nguyệt trên hệ móng đá lớn, lan can, bậc thang và thác nước bên phải | Thử một cụm sân nâng với móng, bậc và lan can có chiều sâu. `NorthGround`, `SouthGround`, đường và `CathedralCourt` hiện gần cùng cao độ trong `tools/build_city_scene.py`; khi nâng nền phải đồng bộ đường đi, collider và vị trí tương tác E |
| Nhịp kiến trúc và lát sàn | Thành phố 00:10 có đài phun giữa các vòng lát đá, bậc bao quanh và trụ lan can; 00:40 thấy lớp chân cột, khung cửa và bậc trước nhà thờ | Tách vật liệu đường đá cuội, quảng trường và tường. `paving` trong script dựng scene và `city_stone.tres` đều tái sử dụng `temple_stone.png`; bố cục sân có thể dùng mesh Blender riêng và tiếp tục tái sử dụng vật liệu chung |
| Các lớp che khuất trong khung hình | Thành phố 00:00, 00:20 và 01:40 có mái nhà/cây ở tiền cảnh, tuyến đi ở giữa và công trình phía sau; một số vùng tiền cảnh mềm hơn vùng người chơi | Bố trí thêm lớp mái/cây ở rìa góc máy, giữ khoảng trống quanh tuyến chính và chân nhân vật. Xác định bố cục trước khi thêm hiệu ứng làm mờ; chưa suy ra được kỹ thuật hậu kỳ của clip |
| Màu ánh sáng theo bối cảnh | Thành phố 00:50 có sắc đá ấm; 01:10 cùng khu nhà thờ chuyển sang xanh lạnh; 01:40 thấy cửa sổ và đèn sáng trên nền phố xanh | Tận dụng `scripts/city_lighting.gd` và `world_clock.gd` đang có, chọn các góc so sánh sáng/chiều/đêm. Giữ mặt đường và silhouette nhân vật đọc được trong bóng; chưa xác nhận độ dài hay cơ chế chu kỳ của game tham khảo |
| Địa hình và thảm thực vật | Clip ngoài trời 00:13,33 có bờ đất lộ mặt bên, tầng cỏ phía trên, thang gỗ và lối đất trống; clip di chuyển 00:00–00:10 có bờ nước và các mảng cỏ cao/thấp xen kẽ | Khi làm vùng ngoài thành, dựng bờ đất, lối lên và ranh giới nước trước; dùng cụm cỏ/bụi/đá lặp có biến thể chiều cao và khoảng cách. Godot có MultiMeshInstance3D để chia sẻ mesh khi số lượng cụm tăng |
| Bố cục khu đền | Clip boss 00:16,67–00:33,33 có sàn các vòng đá, cột nhiều lớp, phù điêu, bậc và chậu lửa ở biên; vùng giao chiến giữa phòng rộng và có sắc lạnh | Tiếp tục dùng nguồn Blender trong `tools/build_architecture.py`, làm rõ lớp chân/đầu cột và điểm nhấn hậu điện, giữ tâm sảnh thoáng cho combat và vùng báo đòn |

Thứ tự ưu tiên cho vòng làm cảnh tiếp theo:

1. Chọn cụm sân nhà thờ làm góc mẫu: chốt cao độ, móng, bậc, lan can và
   đường tiếp cận bằng hình khối. Dùng Blender/Godot đang có; cập nhật script
   dựng scene tương ứng để lần dựng lại không ghi đè bố cục đã chỉnh. Cầu
   `MainBridge`/`WestBridge` hiện là khối hộp; bổ sung vòm và trụ đỡ nhìn rõ
   từ camera khi dựng bản nháp model.
2. Phân biệt vật liệu đường/quảng trường/tường, rồi tăng chi tiết kiến trúc
   ở những vị trí camera nhìn rõ. Giữ collider đơn giản và tái sử dụng mesh.
3. Bổ sung các lớp tiền cảnh và chi tiết ven tuyến đi, đối chiếu cùng góc máy
   ở nhiều giờ bằng đồng hồ hiện tại. Giữ renderer Compatibility.
4. Dùng cách dựng cao độ và cụm cây/cỏ đó cho một đoạn ngoài thành khi phần
   sân mẫu đã ổn. Asset mới được chuẩn bị trong proposal để người dùng duyệt.

Chưa đo được FOV, kích thước model, độ phân giải sprite gốc, cường độ sáng
hay hiệu ứng hậu kỳ của game tham khảo từ những mẫu này. Không lấy các con
số cấu hình của VANITAS làm thông số đã xác minh của Ash of Light.

Agy đã xem thêm năm khung hình đại diện (thành phố 00:10, 00:40, 01:40;
đồng cỏ 00:13,33; đền 00:33,33) và đối chiếu source bằng
`gemini-helium-xhigh`, effort `xhigh`. Đây là review ảnh và implementation;
không phải truy cập thành công tab Reels mới, không chạy game hay test.

## Đánh giá bản mẫu trước khi chỉnh (bd3f7c0)

1. **Bố cục:** sàn vuông lộ cạnh và nền đen tạo cảm giác mô hình nổi. Cảnh
   tham khảo cho cảm giác đứng bên trong một địa điểm lớn hơn khung hình.
2. **Camera:** hiện dùng trực giao, pitch -32°, yaw 45°, size 12.5. Cần thử
   góc nhìn sát trục lối vào và hậu cảnh hơn, rồi so sánh cảm giác chiều sâu.
3. **Kiến trúc:** cột và vật cản hiện còn đơn giản. Cần chân cột, phần thân,
   đầu cột và các lớp bậc có tỷ lệ nhất quán; để vùng đi lại đọc rõ.
4. **Vật liệu:** một texture đá đang phủ gần như toàn bộ phòng, nên các
   thành phần có cùng mật độ chi tiết. Cần phân biệt chức năng từng bề mặt.
5. **Hiệu ứng:** lửa hiện là các hạt cầu nhìn rõ hình học; cần đổi cách tạo
   hình trước khi tăng số hạt hoặc tăng độ sáng.
6. **Sprite:** sprite hiện đã có bốn hướng, nhưng cần kiểm tra thêm dáng
   bước, sự ổn định kích thước và vị trí chân trong lúc di chuyển thực tế.

## Thông số để thử ở vòng dựng cảnh tiếp theo

Các khoảng sau dùng để làm thử A/B trong Godot; chưa thể khẳng định camera
tham khảo dùng projection, FOV hay góc chính xác nào từ các clip này.

- Camera: so sánh cấu hình trực giao đang có với phối cảnh FOV 35–45°;
  thử pitch nhìn xuống 35–45° và yaw 0–15° theo trục chính của phòng.
- Bố cục: có ba lớp tiền cảnh, khu vực đi lại và hậu cảnh; kiến trúc tiếp
  tục ra ngoài khung hình ở các vị trí di chuyển thông thường.
- Nhân vật: bắt đầu kiểm tra ở tỷ lệ khoảng 8–12% chiều cao khung hình
  trong cảnh di chuyển. Điều chỉnh theo khả năng đọc nhân vật và diện tích
  giao chiến, không cố khớp mọi độ phóng trong video.
- Pixel art: chọn một kích thước frame thiết kế thống nhất, chẳng hạn
  64 × 96 hoặc 96 × 128, và xem trực tiếp ở độ phân giải chơi. Đây là đề
  xuất cho asset mới; không phải kích thước sprite đã đo từ Ash of Light.
- Vật liệu: trước mắt cần ba nhóm là sàn, tường/cột và kim loại/đồ trang
  trí; dùng tài nguyên chung trong mỗi nhóm để giữ gọn dự án.
- Ánh sáng: đá lạnh ở vùng chung, nguồn sáng ấm ở các điểm có lửa; không
  tăng ánh sáng toàn cảnh để bù cho sprite khó đọc.
- Hiệu năng: tiếp tục dùng Godot Standard, Compatibility và công cụ có
  sẵn; kiểm tra frame time trên máy hiện tại trước khi thêm hiệu ứng nặng.

## Thứ tự thực hiện đề xuất

1. Chốt một góc máy và một bố cục lối vào/phòng; so sánh ảnh ở cùng độ
   phân giải và cùng vị trí người chơi.
2. Làm rõ tỷ lệ sàn, cột, bậc và điểm nhấn hậu cảnh bằng hình khối trước.
3. Phân biệt vật liệu và chỉnh vùng sáng/tối.
4. Hoàn thiện sprite, bóng chân và silhouette của lửa.
5. Thêm một tương tác hoặc đòn đánh để kiểm tra khả năng đọc chuyển động.

Một vòng dựng cảnh đạt yêu cầu khi nhân vật đọc rõ ở giữa phòng và gần
tường, chân không trượt hoặc nổi khỏi sàn, vật cản không che mất hành
động, và cảnh vẫn có chiều sâu khi đi từ lối vào tới điểm nhấn hậu cảnh.

## Tiến độ áp dụng vào bản mẫu

- Đã dựng lối vào nối đại sảnh, trụ cổng mở và hậu điện; giữ vùng đi lại
  giữa phòng thoáng, mở rộng kiến trúc ra ngoài khung hình.
- Camera đền hiện dùng phối cảnh FOV 24°, pitch -25°, yaw 0°, bám mượt và có
  giới hạn ở các biên. Thành phố dùng cùng pitch/yaw, FOV 18°; xem phần
  đối chiếu ảnh sân nhà thờ ở trên.
- Đã tách sàn phiến đá lớn, tường gạch nhỏ và cột đá chạm; dùng chung
  normal map và tiếp tục giữ renderer Compatibility.
- Lửa dùng một mặt phẳng với shader tạo hình có đầu ngọn, lõi sáng và
  chuyển động theo noise; chậu lửa được tăng tỷ lệ theo kiến trúc mới.
- Kiểm tra tự động bao gồm va chạm hành lang, nối lối vào với sảnh, giới
  hạn camera và đường nhìn tới nhân vật ở các vị trí đại diện.
- Đã thêm tương tác E ở đài lửa: có gợi ý trong phạm vi, phản hồi bằng
  thay đổi ánh sáng và chuyển động của đốm lửa; trạng thái giữ trong phiên chơi.
- Cột và cửa vòm đã thay bằng model dựng trong Blender: rãnh dọc, lớp chân
  và đầu cột, đai đồng, các khối đá ghép và khóa vòm. File `.blend` được giữ
  cùng script dựng lại; Godot dùng `.glb` và vật liệu đá chung của dự án.

## Phạm vi và điều còn chưa xác minh

- Chưa xác định engine, pipeline dựng hình, projection, độ phân giải gốc
  của sprite hoặc bộ hậu kỳ của game tham khảo.
- Chưa đo timing đòn đánh hay xác nhận cơ chế zoom động. Hai clip có mức
  phóng khác nhau không tự chứng minh rằng một camera đang zoom trong game.
- Tài liệu dùng quan sát hình ảnh làm tham khảo. Không đưa frame video,
  model hoặc texture trích từ game tham khảo vào asset của VANITAS.
