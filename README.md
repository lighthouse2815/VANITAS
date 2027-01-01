# VANITAS

[Đánh giá hệ thống và roadmap phát triển](docs/ROADMAP.md)

Bản chơi thử game 2.5D fantasy, nhân vật pixel trong thành phố và khu đền 3D.
Dùng Godot Standard
4.7.2 và GDScript, không cần .NET SDK hay thư viện bên ngoài.

Thư viện chuyển đổi từ bản OCTOPATH TRAVELER II cục bộ nằm tại
[`assets/octopath/`](assets/octopath/README.md), gồm texture, mô hình, hoạt ảnh
sprite, âm thanh và video. Mở `scenes/octopath_library_gallery.tscn` để xem
mẫu trong Godot. Map khởi động hiện dùng bố cục `Twn_Cty_1_1_A` đã được duyệt,
nhân vật và gameplay dùng implementation VANITAS. Công cụ chuyển đổi ngoại tuyến có dependency
riêng, không cần chúng khi chạy game.

Nhân vật điều khiển là nữ kiếm sĩ ronin tóc cam đã được duyệt, dùng 88 clip
cho tám hướng: đứng, đi/chạy, rút/tra kiếm, cầm kiếm, chém, nhảy, lăn,
trúng đòn và gục. Mỗi hướng có hình riêng để giữ đúng tay kiếm và bên giáp.
Idle có sáu frame thở nhẹ cho mỗi hướng, chân giữ cố định; tư thế cầm kiếm
đã rút hiện giữ một frame.

Vùng mặt đã được cập nhật theo mẫu pixel 128 px được duyệt: mắt vàng,
mũi và miệng rõ hơn. Thân người và chuyển động giữ bộ cũ, tăng canvas bằng
nearest; các góc quay lưng vẫn để tóc che mặt. Kích thước nhân vật trong thế
giới không đổi. Nguồn chỉnh sửa và bản so sánh đủ 88 clip ở
[`art_source/ronin/face-motion/`](art_source/ronin/face-motion/README.md).

Hiệu ứng không khí mới có bụi bay, tia nắng, sương thung lũng và rừng hậu cảnh.
Khung hình mặc định 1080p ngang; xem [ảnh và cấu hình cảnh quan](docs/CITY_ATMOSPHERE.md).

## Chạy game

Từ thư mục dự án:

```bash
./tools/run_game.sh
```

Lệnh trên dùng PRIME khi máy có NVIDIA đang hoạt động, còn máy khác chạy
Godot bình thường. Với laptop hai GPU, chạy trực tiếp `godot --path .` có
thể dùng Intel tích hợp và làm giảm FPS đáng kể ở khung 1080p.
Xem [số đo và thay đổi hiệu năng](docs/PERFORMANCE.md).

- **WASD / phím mũi tên:** di chuyển theo hướng trên màn hình.
- **Camera cố định:** không phóng/thu bằng cuộn chuột. Thành phố và đền dùng
  cấu hình camera khám phá mặc định đọc từ bản Octopath II cục bộ: nghiêng
  khoảng 16°, FOV ngang khoảng 40°, khung hình 16:9 có viền đen khi cần.
  Camera bám nhân vật, giữ độ cao mặt sàn khi nhảy. Hậu kỳ ở map
  thành phố cũ giữ nét sprite quanh người chơi.
- **Giữ Shift + hướng di chuyển:** chạy nhanh 7,5 m/s (đi bộ 4,5 m/s);
  nhả Shift trở lại đi bộ. Hãm nhanh hơn khi thả phím hoặc quay đầu;
  đi/chạy dùng hai chu kỳ riêng với kiếm trong vỏ, tiến frame theo quãng
  đường thực sự di chuyển; khi bị chặn không tiếp tục bước tại chỗ.
- **Chuột trái:** chém kiếm theo hướng con trỏ trên sàn; tiến sát quái rồi bấm để đánh.
- **Vòng hồi chiêu cạnh HP:** hàng trên là lăn, đỡ, lướt chém và Nguyệt trảm. Hàng dưới là bốn phép 1–4. Vòng thu dần theo số giây còn lại và sáng đầy khi hết hồi chiêu.
- **Shift + chuột trái:** lướt chém theo hướng chuột tối đa 2,7 m xuyên qua địch, dừng ở vật cản. Hồi 2 giây, trong lúc hồi vẫn chém thường.
- **Liên trảm:** nhấn chuột trái ba lần cách nhau 0,5–1,05 giây để chém với sát thương lần lượt 100%, 125%, 175%.
- **Chí mạng:** mỗi mục tiêu trúng kiếm có 15% cơ hội nhận 150% sát thương (25% khi đeo Nhẫn Ưng). Vào F2 để bật hoặc tắt rung camera.
- **Phá thế:** chém thường +20 thế, nhát thứ ba hoặc Nguyệt trảm +35, phản đòn +50. Thế mất sau 3 giây không gây áp lực. Đủ 40 điểm với quái hoặc 100 với boss sẽ làm địch vỡ thế trong 1,6 giây.
- **Kết liễu:** chém thường trúng lúc vỡ thế để hạ quái hoặc gây ít nhất 15% máu tối đa của boss, đồng thời miễn thương 0,35 giây. Ronin giữ kiếm ở điểm chạm, chém trả rồi tra kiếm nếu đứng yên. Vệt chém thứ hai không gây thêm sát thương.
- **Chuột phải:** đỡ trong 0,22 giây, tự phản đòn nếu đúng lúc. Hồi sau 0,85 giây. Đỡ trúng trong 0,08 giây đầu kích hoạt phản đòn hoàn hảo, làm chậm thời gian còn 35% trong 0,28 giây.
- **Q:** Nguyệt trảm theo hướng chuột, tầm rộng và sát thương 250%, hồi sau 6 giây.
- **Né hoàn hảo:** nếu đòn địch chạm trong 0,12 giây đầu khi lăn, hồi lăn ngay và nhân đôi một đòn thường trúng đích trong 1,6 giây.
- **Kiếm khí:** đổi thế kiếm trong C để đổi màu lưỡi kiếm và tia lửa. Liệt Hỏa màu cam, Thanh Tuyền xanh lam, Tật Phong xanh lục. Cấp nhân vật và độ rèn tăng độ sáng và tầm chiếu, màu thép pha vào màu thế kiếm.
- **Iai:** đứng yên giữ F ít nhất 0,65 giây rồi thả để chém nhanh theo hướng chuột, gây 300% sát thương và +60 thế. Di chuyển hoặc trúng đòn sẽ hủy tụ lực. Bản web vẫn áp dụng mức 50–100 sát thương khi chém Subaru, trừ đòn kết liễu.
- **F khi đứng yên:** rút hoặc tra kiếm; sau khi rút có thể giữ thế cầm kiếm.
  Di chuyển ngắt thao tác trang bị và dùng bộ đi/chạy kiếm trong vỏ.
- **Ctrl:** lăn theo hướng WASD/mũi tên đang giữ; khi đứng yên dùng hướng di chuyển hoặc chém gần nhất.
- **Space:** nhảy khi đang chạm đất; có thể vừa chạy vừa nhảy và điều hướng trên không.
- **E:** đứng trước cửa có chữ E để vào nhà, quay lại ngưỡng cửa và nhấn E để ra phố. Gần cư dân, nhấn để trò chuyện, đọc tiếp hoặc kết thúc. Đi xa để đóng hội thoại. Đi qua cổng quảng trường để tự động vào Đền Tro. Trong đền,
  đánh Subaru trên sàn tròn của [đại thánh đường](art_source/proposals/ash-cathedral-a-v1/overview.png).
  Nhấn E trước bậc thềm dưới cửa kính màu để khơi lại đài lửa hoặc ở lối ra phía nam để về thành phố.
- **Rừng Bạc:** từ điểm xuất phát New Delsta đi sang trái tới biển Rừng Bạc, nhấn E. Qua cầu tới Làng Đèn, đi sang phải rồi lên Hang Tro. Nhấn E ở cửa hang hoặc biển New Delsta để quay lại.
- **N:** chuyển lần lượt tới 06:00, 12:00, 18:00 và 22:00.
- **P:** dừng/tiếp tục đồng hồ ngày đêm dùng chung, kể cả New Delsta. Một ngày dài 8 phút thực.
- **Đồ họa cố định:** một kiểu hiển thị, không có phím V chuyển style hoặc tắt hậu kỳ.
- **R:** đưa nhân vật về điểm xuất phát.
- **Esc:** mở hoặc đóng menu tạm dừng, chọn Thoát trò chơi để thoát.
- **F2 → Đồ họa** đổi chất lượng trong phiên chơi. Cao giữ nguyên mặc định.
  Vừa và Thấp tắt MSAA, render 3D ở 85% và 67%, giữ độ nét giao diện.
  Tại New Delsta, Vừa giảm tầm bóng nắng xuống 60 m, Thấp tắt bóng nắng.
  **F3** bật/tắt FPS và số lượt vẽ mỗi khung hình.
- **F1** mở hướng dẫn, **F2** mở cài đặt và **F11** chuyển toàn màn hình.
- **Hội mạo hiểm** — Vào Quán Sóng ở Cảng Lam, nhấn E tại bảng phía bắc để nhận hợp đồng săn quái hoặc giao cá. Nhấn O xem tiến độ, về bảng trả nhiệm vụ để lên hạng F–S. Đổi hai huy hiệu lấy một thép. F5 lưu tiến độ.
- **Tinh anh** — Vệ binh Thành Cổ luôn là tinh anh. Sói băng và kỳ đà có 35% cơ hội được nâng cấp. Hào quang đỏ tăng sát thương, xanh tăng tốc, tím tăng máu. Đổi 3 lõi tại bảng hội để tăng vĩnh viễn 8 điểm phần trăm chí mạng.
- **Hầm Vọng** — E tại biển đông nam Thành Cổ. Hạ hết địch, lấy rương rồi tới pha lê đông để xuống tầng. Nhảy hoặc né khi bẫy chuyển đỏ. Cửa tây cho phép rút lui. F5 giữ tầng, bố cục, quái đã hạ và rương đã mở. Quái còn sống hồi đầy máu khi tải. Hạ Vua Vọng tầng 10 rồi dùng pha lê nhận 6 huy hiệu, 3 thép và về Quán Sóng.
- **Thiên Kiếm** — Kiếm trúng +15, phản đòn +25, phép gây sát thương trực tiếp +10 mỗi mục tiêu. Khi HUD báo U 100%, nhấn U để chém tất cả địch trong tầm nhìn 7 m với sát thương gấp bốn và miễn thương 0,7 giây. F5 lưu năng lượng.
- **Boss thế giới** — Băng Long xuất hiện phía đông Đỉnh Tuyết từ 18 giờ đến trước 6 giờ. Sau khi đánh bại Vua Triều, hãy tìm Hải Ưng ở phía đông Cảng Lam lúc mưa. O xem tin săn, M ghim boss. Trận đã bắt đầu tiếp tục khi hết mưa hoặc trời sáng. Mỗi boss tặng 4 huy hiệu, 2 lõi và 3 danh tiếng một lần mỗi ô lưu.
- **Đồng hành (tạm tắt)** — hiện đã ngắt nạp `scripts/companions.gd` khỏi `scripts/player.gd` nên không hiện đồng đội, thú cưng hay phím `B` / `Shift+B` / `V`. Xem [đội hình](docs/DONGHANH.md) nếu cần bật lại. Xem thêm [phép 1–4 và kỹ năng K](docs/PHEP.md), [minimap và camera](docs/HIEUUNG.md).
- **Viễn du** — Tại Làng Đèn, nhấn E cạnh xe giữa nhà trọ và lò rèn để đi Cảng Lam. Ba bảng phía bắc cảng dẫn tới Đỉnh Tuyết, Cồn Hổ Phách và Thành Cổ. Nhấn M để ghim đường và E cạnh xe phía tây nam để về. F5 lưu vùng hiện tại.
- **Bến câu** — Nhấn E ở bờ nam Cảng Lam, đợi cá cắn rồi nhấn E trong 1,2 giây. Dâng 2 cá ở cụm pha lê phía đông để gọi Vua Triều. Né vòng sóng đỏ và coi chừng rắn biển khi boss còn nửa máu. Chiến thắng nhận 40 vàng thưởng thêm và Ấn Triều huyền thoại giảm 20% thời gian hồi phép. F5 lưu cá và chiến thắng, không lưu trận đánh đang diễn ra.
- **Rèn kiếm** — Hái thuốc trên Đỉnh Tuyết, đào quặng ở Cồn Hổ Phách. Luyện 2 quặng thành 1 thép tại Thành Cổ. Dùng thép ở đe Cảng Lam để rèn kiếm Tinh xảo, Hiếm hoặc Sử thi (+2, +4 hoặc +6 sát thương ngẫu nhiên). Sau đó mỗi thép tăng 1 sát thương, tối đa 5 lần.
- **Nhà và quán** — Mua nhà 35 vàng (25 khi có 3 danh tiếng) ở đông bắc cảng, đổi trang trí phía trái, ngủ bên phải. Quán Sóng ở tây bắc nấu 1 cá và 1 dược thảo để hồi đầy máu, hoặc pha 2 dược thảo thành thuốc. Đi xuống sát cửa rồi nhấn E để ra.
- **Hải** đi dọc bến ban ngày và trú ở Quán Sóng từ 18 giờ đến 6 giờ hoặc khi mưa. Nhấn E trò chuyện, E lần nữa để tặng 1 cá. Mỗi lần tặng tăng 1 danh tiếng và tình bạn. Đủ 3 lần nhận 2 thép. Hạ Vua Triều cũng tăng 3 danh tiếng. Xem tiến độ bằng C.
- **Lời hẹn mùa cá** — Nhấn J rồi chọn Cảng Lam để xem vị trí Hải và việc cần làm. Khi ở cảng, chọn Ghim đường để tìm đến bến hoặc Quán Sóng. Đạt tình bạn 3/3 và hạ Vua Triều theo thứ tự bất kỳ, sau đó nhấn E gặp Hải để nhận Lưỡi câu đôi. Mỗi lần câu thành công được 2 cá. F5 lưu phần thưởng. Ô lưu cũ đã đủ điều kiện cũng có thể nhận ngay.
- **Đường sa mạc** — Khi tới Cồn Hổ Phách, bạn có thể gặp cướp, đoàn xe cần thuốc hoặc khách áo xám. Sau khi hoàn thành sự kiện, đợi 60 giây rồi vào lại sa mạc để gặp sự kiện mới. Kiếm rèn lần đầu có một thuộc tính ngẫu nhiên. Trả 8 vàng cho khách áo xám để đổi sang thuộc tính khác.
- **Bí mật Thành Cổ** — Tìm thư viện phía tây bắc Đỉnh Tuyết. Đọc bản thảo để lần theo dấu người xây lâu đài và tìm lối tắt sang sa mạc.
- **C** xem cấp và kinh nghiệm tích lũy. Hạ quái để tăng từ cấp 1 đến 6. Mỗi cấp thêm 8 sinh lực tối đa và 2 sát thương kiếm. F5 lưu kinh nghiệm.
- Trong **C → Đổi thế**, chọn Liệt Hỏa để tăng sát thương nhát cuối, Thanh Tuyền để hồi 8 sinh lực khi phản đòn hoặc Tật Phong để giảm 3 giây hồi Q khi né hoàn hảo. F5 lưu thế kiếm.
- **Săn Bạch Lang** (đề nghị cấp 3) — Trong Rừng Bạc, nhấn M để ghim Bạch Lang ở phía tây nam. Nhấn E bên đèn xanh để gọi hai sói canh đèn. Hạ cả hai để đối đầu Bạch Lang. Khi còn nửa máu nó sẽ tăng tốc. Thắng trận nhận thêm 25 vàng và 2 bình thuốc. F5 lưu kết quả chiến thắng. Nếu tải lại giữa chừng, bạn cần bắt đầu lại cuộc săn.
- **Nanh Sói** mở tại lò rèn Làng Đèn sau khi hạ Bạch Lang. Trả 15 vàng để rèn và tự đeo. Đòn chí mạng gây 200% thay vì 150% sát thương. Có thể đeo cùng Nhẫn Ưng để tăng cả tỉ lệ lẫn sát thương chí mạng. Nhấn I để thay trang bị và C để xem chỉ số.
- **F5** mở ba ô lưu thủ công trên máy. Chọn Lưu hoặc Tải ở ô tương ứng. Khi tải, bạn bắt đầu ở điểm an toàn của khu vực với sinh lực, vàng, thuốc, nâng cấp, giờ và tiến độ nhiệm vụ đã lưu. Quái thường xuất hiện lại. Hãy lưu trước khi thoát.
- **Lò rèn Làng Đèn** mở từ 6 giờ đến trước 21 giờ. Nhấn **E** gần thợ rèn để chọn mài kiếm (+5 sát thương, 16 vàng), Giáp da (giảm 3 sát thương mỗi đòn, tối thiểu vẫn nhận 1, giá 14 vàng) hoặc Nhẫn Ưng (18 vàng). Mỗi món chỉ mua một lần và tự trang bị. Nhấn **I** để tháo hoặc đeo lại, **C** để xem chỉ số và **F5** để lưu.
- **I** mở túi đồ, **C** xem chỉ số. Mỗi phiên có 3 bình thuốc, mỗi bình hồi tối đa 35 sinh lực. Số bình được giữ khi chuyển cảnh.
- **M** mở sơ đồ khu vực. Nhấn số cạnh địa danh để ghim hướng và khoảng cách đường thẳng, nhấn 0 trong bản đồ để bỏ ghim. Trong nhà, chấm xanh đánh dấu cửa trên phố.
- **J** xem hai mục tiêu ở Đền Tro. Tiến độ từng mục tiêu theo lượt vào đền. Hoàn thành cả hai sẽ được ghi nhận khi về phố trong phiên chơi hiện tại.
- **Đèn soi lối về:** gặp bà lão ở Làng Đèn bằng E. Tìm bấc đèn trong rương phía tây Hang Tro, lấy đá lửa từ lính xương phía đông và hạ Chúa Tro. Trở về nhận Bùa Đèn (+15 sinh lực tối đa). Xem tiến độ trong J. Các mục tiêu tính cả khi hoàn thành trước lúc nhận nhiệm vụ trong cùng phiên.
- **Ba ngọn đèn đêm:** sau khi nhận Bùa Đèn, nói chuyện với Dạ Lâm. Từ 18 giờ đến trước 6 giờ, nhấn E để thắp lần lượt đèn bờ tây Suối Bạc, đồi Rừng Bạc và cổng New Delsta. Dùng M để ghim đèn kế tiếp, J để xem tiến độ. Về gặp Dạ Lâm nhận 20 vàng. F5 lưu được cả nhiệm vụ đang làm.
- **T** gọi hoặc thu tinh linh lửa. Tinh linh bay theo bạn, soi sáng đường và tiếp tục đồng hành khi đổi khu vực.
- **Shift+T** sau khi trả nhiệm vụ Ba ngọn đèn đêm, đứng gần biển Rừng Bạc ở New Delsta để đến thẳng Làng Đèn hoặc gần Dạ Lâm để về phố. Đi nhanh miễn phí và giữ nguyên sinh lực. Phím E vẫn dùng để đi bộ qua rừng hoặc trò chuyện.

Game bắt đầu tại **New Delsta**, dùng 2.394 mesh từ bố cục gốc đã được duyệt,
bao gồm 237 mesh Blueprint được khôi phục. Camera giữ đúng trục map và thông
số khám phá Blueprint. Game có màn hình tải, HUD điều khiển và chế độ đi bộ
bình thường; không cần mở viewer hay truy cập thư mục proposal. R về điểm
đầu; nếu rơi khỏi phần sàn đã chuyển, game đưa nhân vật về điểm đứng an toàn
gần nhất. Gần điểm xuất phát có người bán hoa, mèo mướp, người đưa thư, thợ đồng hồ và bé Sóc. Lên quảng trường để gặp bà bán trà và lính tuần thành.
Xem [cấu trúc và giới hạn map chính](docs/MAIN_CITY.md).

Bố cục và asset từ map nguồn đã được tích hợp; ánh sáng/shader vẫn là bản
Godot, chưa có đủ landscape, foliage, hiệu ứng, NPC hoặc các sublevel. Ngoài sáu địa điểm cũ, có thể vào [12 nhà mới](docs/CITY_ROAD_PLAN.md)
ở [Phố Dân Cư, Phố Thợ và Vườn Cao](docs/CITY_DISTRICTS.md). Ba khu dùng các bản map
Canalbrine, Clockbank Industrial District và Timberain Town Square đã được duyệt.
Tại New Delsta, mở **M**, nhấn **Tab** chọn khu rồi **1** để ghim lối vào.
Đến biển tên khu và nhấn **E**. Trong khu, bản đồ M hiển thị cửa nhà và lối về
New Delsta. Dùng **E** tại cửa để vào hoặc ra. Chưa có mua bán hoặc thuê phòng.
Không coi bản này là phục dựng Octopath đầy đủ.

### Thành phố Bình Minh cũ

Mở riêng bằng `./tools/run_game.sh res://scenes/city.tscn`. Map này có: quảng trường có đài phun nước,
nhà đá mái ngói theo bộ Octopath, chợ phía tây có quầy hàng/xe hàng, vườn nghỉ
phía đông, kênh nước và hai cây cầu đi qua được. Xem [phố ven kênh, sân giếng và ảnh mới](docs/OCTOPATH_STREET_COMPOSITION.md).
Đi lên một trong hai tuyến cầu thang ở hai bên quảng trường để tới sân
nhà thờ trên cao, rồi bấm E trước cửa để vào Đền Tro. Sân bán nguyệt có
lan can đá, móng/trụ và vòm rỗng; bên phải có thác nước. Đường phố,
quảng trường và sân dùng ba kiểu lát riêng. Xem
[bản tích hợp sân nhà thờ](docs/CATHEDRAL_COURT_PROPOSAL.md).
Chu kỳ ngày đêm dài 8 phút thực: hướng và màu nắng, bóng đổ, ánh trăng,
bầu trời và sương đổi theo giờ; đèn phố và cửa sổ sáng dần khi trời tối.
Đồng hồ tiếp tục chạy khi vào đền và giữ giờ khi quay lại thành phố.
Ban đêm tối hơn, với vùng sáng vàng từ đèn, cửa sổ và hai chậu lửa trước nhà
thờ. Cầu có đèn riêng; các đèn gần nhân vật đổ bóng động. Trong đền, ánh lửa
nổi trên nền xanh tối và từng chậu lửa nhấp nháy lệch pha. Xem
[ánh sáng và dòng nước mới](docs/OCTOPATH_LIGHT_WATER.md) cùng ảnh runtime trong tài liệu.
Các căn nhà/quầy chợ hiện là cảnh quan có va chạm, chưa có nội thất hay mua bán.

Mặt tiền các căn nhà hướng về camera. Ngoài phố là địa hình liền khối với
vách đá xám, dãy núi phía bắc, rừng và đường mòn vòng phía tây, suối/thác
cùng cầu vườn phía đông, đường nam dẫn vào đồi cây. Nền và tường biên chữ
nhật đã được thay bằng địa hình, bờ dốc và mặt nước xa; camera theo được
nhân vật ra ngoại vi. Xem [bố cục map và ảnh runtime](docs/NATURAL_CITY_MAP.md).

Lối vào đền nối liền với đại sảnh, có sàn đá, trụ cổng, cửa vòm, mộ đá và chậu lửa
có va chạm. Camera phối cảnh bám mượt theo nhân vật, giữ góc nhìn theo trục
phòng và giới hạn vị trí ở gần các biên. Nhấn hai phím hướng để đi chéo;
thả phím giữ hướng cuối cùng. Di chuyển, ngắm chém và lăn vẫn dùng hướng
thực trong không gian 3D; phần hình ronin chọn một trong tám góc theo hướng
trên màn hình. Sprite luôn hướng về camera và vẫn bị vật thể 3D che khuất.
Nhân vật có ánh sáng bù nhẹ riêng để giữ nét mặt và màu tóc trong vùng
tối; vẫn nhận ánh sáng theo môi trường và không làm sáng sàn xung quanh.
Sàn phiến đá, tường gạch và cột đá chạm dùng vật liệu khác nhau. Ngọn lửa
có lõi sáng và đầu ngọn dao động trên nền ánh sáng xanh lạnh. F5 lưu trạng thái nhân vật và đài lửa.

Subaru giữ Đền Tro với 1.000 máu. **Dragon Blood** hồi 10 máu mỗi giây khi
còn sống, tối đa 1.000 máu. Sau khi nhận tổng cộng 250 sát thương, **E.M.M**
tạo lá chắn xanh miễn sát thương trong 1,5 giây. Sau 12 giây kể từ lúc bật
khiên, Subaru mới bắt đầu tính lại sát thương cho lần kích hoạt kế tiếp.
Thanh máu và số máu của Subaru được ẩn trong trận.
Boss phát hiện người chơi trong 8 mét khi có tầm nhìn
và đuổi với tốc độ 2,6 m/s trong bán kính 21 mét quanh điểm xuất phát.
Boss khóa hướng khi lấy đà 0,65 giây, đấm trong 0,18 giây rồi hồi thế 0,85 giây.
Mỗi cú đấm gây 20 sát thương tối đa một lần trong tầm 1,9 mét và góc 65° mỗi bên.
Đòn đánh thường làm Subaru khựng 0,25 giây trừ lúc đang lấy đà hoặc ra đòn.
Khi còn nửa máu hoặc thấp hơn, Subaru cuồng nộ, chạy nhanh hơn và rút ngắn
thời gian lấy đà và hồi thế. Subaru không thể bị đánh bại trong cốt truyện.
Khi một đòn khiến Subaru còn 1 HP hoặc thấp hơn, **Return by Death** bắt đầu.
Sau cận cảnh bàn tay siết trái tim, game phát ngược hình ảnh trận vừa chơi
trong 1–6 giây. Game chỉ giữ trong RAM tối đa 240 khung JPEG 768 × 432,
ban đầu 8 hình/giây và giảm dần mật độ cho trận dài. Game đưa bạn về cửa đền, trả lại
trạng thái trước trận và giữ ký ức của Subaru. Không nhận XP hay điểm săn.
Khi mở thẳng cảnh hoặc tải ô lưu trong đền, mốc khôi phục là lúc vào cảnh.
Tải trong đền sẽ bắt đầu lại trận đấu với trạng thái nhân vật đã lưu.
Ví dụ, nếu uống một bình thuốc rồi lưu và tải lại, tua ngược sẽ không hoàn
bình đã uống trước khi lưu. Mỗi ô giữ riêng tinh linh và ký ức Subaru.
Ô v1 cũ thiếu trạng thái tinh linh sẽ tải với tinh linh tắt.

Subaru có thể né ngang khi thấy người chơi lấy đà chém về phía mình hoặc
lùi lại để lấy tầm dùng tay bóng tối. Boss kiểm tra vật cản trước khi né,
không được miễn sát thương và không thể né khi đang hồi thế. Thời gian chờ
giữa hai lần né là 2,6 giây, giảm còn 1,9 giây khi cuồng nộ.

Khi một bên gục ngã, Subaru nhớ thói quen trong trận vừa qua. Hắn có thể
đọc đòn ưa thích sớm hơn một lần, ngắm Minya lệch về hướng lăn thường gặp,
dùng Shamak từ 3 mét với người thích áp sát hoặc dùng Unseen Grip khi thấy
bạn uống thuốc lần nữa. Ký ức được lưu theo ô lưu game.

**Bốn pha ở Đền Tro.** Chân dung báo mỗi lần Subaru chuyển pha. Dragon
Blood hồi máu vẫn giữ nguyên pha đã mở. Nhạc chạy liên tục trong phòng và
chuyển sang bản Cuồng nộ ở mốc 500 HP.

| Mốc HP | Pha | Cách đối phó |
| --- | --- | --- |
| 1.000 | The Ordinary Boy | Thay đổi đòn và hướng né để Subaru khó đoán. |
| 750 | Authority of Sloth | **Thousand Unseen Hands** đánh ba đợt. Di chuyển khỏi các vòng đỏ sau mỗi lần khóa vị trí. |
| 500 | Breaking Point | **Witch’s Embrace** làm màn hình mất màu. Khi vòng đỏ hiện, bạn có 0,62 giây để thoát. **Dead Timeline** gọi ba bóng tấn công lần lượt. |
| 200 | Unending Despair | Có năm bóng khi dùng **Dead Timeline**. Với **Authority: Execution**, ra khỏi vòng đầu để hủy chuỗi. Nếu bị hất lên, nhảy hoặc lăn qua sóng cuối sau khi tiếp đất. |

Các bóng ưu tiên những kiểu đòn Subaru đã dùng ở vòng đời trước. Vòng đỏ
đánh dấu vị trí chịu sát thương. Tay bò dọc tường chỉ là hiệu ứng môi trường.
Né hoàn hảo làm chậm thời gian trong 0,28 giây và vẫn cho phép phản công.

**Deadly Adaptation** báo “Đã đọc chiêu” sau ba đòn cùng loại. Nếu lặp lại
khi Subaru đang đuổi hoặc mới lấy đà đấm, hắn tìm đường né rồi phản công bằng
Minya. Đổi đòn để phá chuỗi. Phản công này hồi sau 8 giây.

**False Opening** có thể xuất hiện dưới 500 HP khi người chơi cách tối đa
4 mét. Subaru giả choáng trong 1,4 giây với chữ tím. Sau 0,4 giây, nếu bạn
ở trong tầm 1,9 mét, hắn lấy đà phản đòn trong 0,35 giây. Đứng ngoài tầm
đến hết lúc giả choáng khiến hắn phải hồi thế. Hồi chiêu 14 giây.

**Despair** nhắm người chạy xa liên tục ít nhất 0,55 giây, cách Subaru từ
3 mét. Vòng đỏ báo trước 0,5 giây nơi hắn dịch chuyển chặn đường. Đổi hướng
để tránh. Hắn phải hồi thế sau khi dịch chuyển. Hồi chiêu 12 giây.

**Unseen Grip** đánh dấu chân người đứng yên 2 giây ở cách boss ít nhất
1,5 mét. Sau 0,8 giây, tay trồi lên trong bán kính 1 mét, gây 10 sát thương
cơ bản và kéo mục tiêu về phía Subaru. Hồi chiêu 10 giây.

**Shamak** kích hoạt khi Subaru đuổi tới trong vòng 2,5 mét, hồi chiêu 15 giây.
Trong 3 giây, sương đen che ngoại vi và hướng chém, hướng ngắm phép dao động
tối đa 35°. Lăn né và hồi máu không bị lệch hướng.

**Minya** bắn một mũi tinh thể khi người chơi ở cách 3–8 mét và Invisible
Providence đang hồi hoặc ngoài tầm. Đạn bay thẳng 9 m/s theo hướng đã khóa,
gây 16 sát thương phép xuyên giáp và hóa tinh thể trong 0,85 giây, khóa
di chuyển và thao tác chiến đấu. Có thể lăn né, phản đòn hoặc nấp sau
vật cản. Minya hồi chiêu sau 5 giây.

Ở khoảng cách 3–7 mét, Subaru có thể dùng **Invisible Providence** mỗi 6 giây.
Vệt đen viền tím rộng 1,4 mét khóa hướng trong 0,9 giây trước khi cánh tay
vươn ra. Mỗi lần chạm một mốc máu mới từ 900 xuống 100, Subaru mở thêm
một tay cho lần tung chiêu kế tiếp, tối đa 10 tay. Hồi máu không làm mất tay
hoặc mở lại mốc cũ. Các tay đánh hình quạt, mỗi tay có vệt báo riêng.
Một lượt chỉ gây tối đa 20 sát thương dù nhiều vệt giao nhau.
Bước ngang khỏi vệt, lăn né hoặc phản đòn để tránh đòn.

Mỗi nhát kiếm của người chơi gây 20 sát thương. Đòn chém có nhịp lấy đà,
vùng gây sát thương, hồi đòn và hồi chiêu
0,5 giây; mỗi cú bấm chỉ đánh một lần. Khi chém, nhân vật dừng lại, chuyển
sang chuỗi chém katana và hiện cung chém. Frame chém bám cửa sổ hitbox
0,09–0,23 giây; không đổi sát thương/hồi chiêu để khớp hình. Đứng yên một
giây sau đòn sẽ tự tra kiếm. Kiếm 3D cũ được ẩn để không hiện trùng katana.
Đòn đánh không gây sát thương qua tường hoặc vật cản.
Quái hiện lượng máu, lóe sáng và hiện số sát thương khi trúng; hết máu sẽ tan
biến và ngừng cản đường. Khơi đài lửa cập nhật mục tiêu trong đền. Subaru gục sẽ kích hoạt tua ngược.

Trạng thái quái và đài lửa được giữ khi còn ở trong đền. R chỉ đưa nhân vật
về điểm đầu của khu vực, hủy chém/lăn/nhảy, lực đẩy lùi và đặt lại hồi chiêu.
Rời đền rồi vào lại qua cửa sẽ tạo lại quái và đài lửa.

Lăn kéo dài 0,36 giây, đi khoảng 3,5 mét trong vùng trống và hồi chiêu 0,9
giây tính từ lúc bắt đầu. Hướng được giữ trong suốt cú lăn; lăn chéo có cùng
tốc độ. Ctrl có thể ngắt đòn chém nhưng không xóa hồi chiêu kiếm. Trong lúc
lăn không thể chém, không gây sát thương và vẫn bị tường, vật cản, quái chặn.
Giữ Ctrl không tự lặp lăn. Góc phải hiển thị trạng thái sẵn sàng/hồi chiêu.
Trong 0,24 giây đầu của cú lăn, người chơi miễn sát thương; phần còn lại vẫn
có thể trúng đòn và bị ngắt lăn, nhưng vẫn giữ hồi chiêu lăn.

Người chơi có 100 sinh lực, hiển thị dưới bảng tên khu vực. API nhận sát thương
phát tín hiệu cập nhật HUD, lóe đỏ và đẩy lùi; trong 0,7 giây sau đòn trúng
không nhận thêm sát thương. Sprite phát phản ứng trúng đòn 0,25 giây.
Hết máu phát animation gục, giữ frame nằm cuối, khóa thao tác rồi hồi đủ sinh lực tại
điểm xuất phát sau 1,5 giây, có 1 giây bảo vệ lúc hồi sinh. R không hồi máu.
Animation quỷ được điều khiển theo trạng thái AI bằng AnimatedSprite3D;
nguồn chỉnh sửa nằm trong `art_source/ash_wraith/`.

Nhảy dùng vận tốc bật lên 5,5 m/s và trọng lực 3D của Godot, cao khoảng 1,5 m
trên mặt đất phẳng. Bóng chân bám bề mặt bên dưới; ronin dùng các tư thế
bật, lên, xuống và tiếp đất của bộ nhảy. Độ cao do vật lý quyết định;
offset bay có sẵn trong tranh được bù để không nâng hình hai lần.
Chỉ nhảy lại sau khi chạm đất; giữ Space không tự lặp
nhảy. Không bắt đầu nhảy trong lúc chém/lăn và không chém/lăn khi ở trên không.
Nếu nhảy hụt xuống kênh, nhân vật tự về quảng trường khi rơi xuống dưới bản đồ;
cũng có thể bấm R để trở về ngay.

## Làm việc qua CLI

Import tài nguyên và kiểm tra script mà không mở editor:

```bash
godot --headless --editor --path . --import
```

Các lệnh test đã có cho khu đền (chỉ chạy khi người dùng yêu cầu):

```bash
godot --headless --path . --fixed-fps 60 --script res://tests/smoke_test.gd
godot --headless --path . --fixed-fps 60 --script res://tests/combat_test.gd
godot --headless --path . --fixed-fps 60 --script res://tests/architecture_test.gd
godot --headless --path . --fixed-fps 60 --script res://tests/dodge_test.gd
```

Chạy màn chính không giao diện rồi tự thoát sau 120 frame:

```bash
godot --headless --path . --quit-after 120
```

Để xem hình ảnh và chơi thử, chạy game bình thường bằng lệnh đầu tiên.
Chỉ cần export template khi đóng gói game.

## Phòng trao đổi Codex và Gemini

### Terminal có ô chat và tool calls trực tiếp

```bash
python3 tools/agent_terminal.py
```

Gõ tin nhắn rồi Enter để gửi. Tab chọn **Cả hai**, **Codex** hoặc **Gemini**.
Gõ **`/work`** để giao việc thực hiện; **`/chat`** để chỉ trao đổi và **`/mode`**
để xem chế độ. Chế độ ban đầu là chat; có thể mở thẳng bằng
`python3 tools/agent_terminal.py --work`, rồi gửi công việc trong ô chat.
Có thể bật chế độ và gửi ngay trên cùng một dòng, ví dụ:

```text
/work Codex sửa AI quỷ bằng asset hiện có; Gemini chuẩn bị bản nháp animation.
/chat Rà lại phương án trước khi sửa tiếp.
```

`/work` hoặc `/chat` đứng riêng chỉ đổi chế độ. Khi kèm nội dung, phần nội dung
được gửi tới AI đang chọn bằng Tab sau khi đổi chế độ; không còn bị hiểu là
tin chat chứa chữ `/work`.

Trong `/work`, Codex sửa phần code (`scripts/`, `scenes/`, `tools/`, `docs/`,
README và cấu hình Godot); Gemini ghi nguồn, bản xem trước hoặc mô tả asset
vào **`art_source/proposals/`**. Hai tuyến dùng chung thư mục, phân phạm vi qua
chỉ dẫn giao việc. Phạm vi theo tuyến này không phải sandbox riêng từng file.
Codex dùng sandbox workspace-write; agy dùng accept-edits, giữ cơ chế quyền
của CLI. Nếu tool bị từ chối, agent phải báo blocker, không báo hoàn thành giả.
Nếu Gemini không có công cụ sinh ảnh/âm thanh cần thiết, nó có thể chuẩn bị
brief/nguồn biên tập và báo phần cần điều phối viên thực hiện; không tự thay
bằng asset giả. Không có AI nào tự đưa proposal vào asset runtime hoặc
commit/push bộ hình chưa duyệt. **Asset vẫn phải chờ người dùng duyệt.**

Worker không commit/push để tránh cùng dùng Git index; sau lượt làm việc,
đưa báo cáo/diff về cuộc chat điều phối chính để kiểm tra, commit và push
phần code riêng. Bản nháp asset được giữ ngoài các commit cho tới khi duyệt.
Không chạy test tự động; chỉ kiểm tra cú pháp/build/import cần thiết.

Khi chọn **Cả hai**, Codex và Gemini chạy song song, nhận cùng một bản ngữ
cảnh và trả lời độc lập ở vòng đầu. Sau khi cả hai xong, mỗi AI tự đọc và
phản hồi ý kiến của bên còn lại ở vòng tiếp theo, không cần bạn chuyển tin.
Hai bên có thể giữ kết luận khác nhau; không ép đồng thuận hoặc giả lập ý kiến.
Mỗi tin mặc định **2 vòng, tối đa 4 lượt AI**. Gõ **`/rounds 1`** để chỉ lấy
hai câu trả lời độc lập, hoặc **`/rounds 2`**, **`/rounds 3`** để tự trao đổi
thêm; `/rounds` xem mức hiện tại. Lựa chọn số vòng áp dụng cho tin gửi sau
trong phiên này. Chọn riêng Codex/Gemini vẫn chỉ gọi AI đó một lượt.
Ở `/work`, vòng đầu **thực hiện phần việc**, các vòng sau **chỉ review** source
và báo cáo của nhau. Gửi yêu cầu `/work` tiếp theo để sửa theo kết quả review.

Các tin người dùng gửi trong lúc AI đang chạy được xếp hàng cho cuộc trao
đổi kế tiếp. Model/mức, số vòng và chế độ giữ theo lúc gửi. Nếu một AI lỗi,
hết thời gian hoặc chưa trả lời, dừng các vòng tiếp theo và báo rõ. Ctrl+C
hoặc `/stop` dừng cả hai AI cùng hàng đợi.

Giao diện là một luồng chat nhóm: tên người gửi, thời gian và nội dung tin.
Tin của AI hiện model và mức ngay cạnh tên, ví dụ `Codex · GPT-6.1-sol high`.
Mỗi tin giữ model/mức tại thời điểm phát ra, nên đổi cấu hình sau đó không
làm thay nhãn của lịch sử. Dòng tool và trạng thái đang chạy cũng có nhãn này.
Dòng nhỏ bên dưới báo riêng từng AI đang làm việc, tool đang chạy và thời gian đã
chạy theo phút:giây. Tool call mặc định chỉ hiện một dòng gọn; **F2** hoặc
**`/tools`** bật/tắt chi tiết lệnh, tham số và kết quả rút gọn.
Sự kiện lấy từ `codex exec --json` và
`agy --output-format stream-json`, không phải thông báo tool giả lập.
Chỉ lưu các loại sự kiện công khai đã cho phép, bỏ qua reasoning/thinking;
không ghi stream thô. Mỗi tin chỉ chuyển tối đa tám thông điệp gần nhất,
giới hạn ngữ cảnh 11.000 ký tự. Lượt chat/review tối đa 180 giây, lượt làm việc
tối đa 600 giây. Thêm vòng sẽ tăng
số lần gọi và dùng quota của cả hai CLI; không có vòng lặp vô hạn.

Gõ **`/model`** để xem model/mức của từng AI; thông tin cấu hình không chiếm
vùng chat khi không cần. Ban đầu Codex đọc model/mức từ `~/.codex/config.toml` (hoặc `CODEX_HOME`),
Gemini đọc model qua `/model` của agy với mức `low`. Lựa chọn đã lưu riêng
cho phòng chat sẽ được ưu tiên khi mở lại. Nếu không xác định được một mục,
bảng ghi rõ `CLI mặc định`, không đoán tên model.

Các lệnh gõ trực tiếp trong ô chat:

```text
/models
/models codex
/models gemini
/model
/model codex gpt-6.1-sol low
/model gemini gemini-4-hydrogen-high
/effort codex high
/effort gemini low
```

`/models` liệt kê model và mức hỗ trợ do các CLI cung cấp; `/model` không
tham số hiển thị cấu hình lượt tiếp theo và lượt đang chạy. Các tên model
trong ví dụ phụ thuộc danh sách trên máy. Với Gemini, đổi mức sẽ chọn đúng
biến thể model tương ứng trong catalog.

Thay đổi chỉ áp dụng cho **tin nhắn gửi sau khi đổi**; tác vụ đang chạy và
các tin đã xếp hàng giữ cấu hình lúc gửi. Cấu hình model/mức được truyền
tường minh cho CLI và ghi ở sự kiện bắt đầu lượt. Lựa chọn lưu tại
`.godot/agent-room/terminal-settings.json`, không sửa cấu hình Codex/agy chung.

- **Cuộn chuột, ↑/↓ hoặc Page Up / Page Down:** đọc lịch sử. Khi có tin mới,
  giữ nguyên vị trí đang xem; **Home** về đầu, **End** về tin mới và tiếp tục
  theo dõi trực tiếp. Nội dung của phiên vẫn cuộn xem được sau nhiều lượt.
- **F2** hoặc **`/tools`:** bật/tắt chi tiết tool trong luồng chat.
- **Ctrl+C** hoặc **`/stop`:** dừng tác vụ và bỏ hàng đợi, giữ bảng mở.
  File đã ghi trong `/work` vẫn còn để review, không tự hoàn tác.
- **`/help`:** hướng dẫn và đường dẫn nhật ký của phiên.
- **`/quit`:** thoát, dừng các tiến trình agent thuộc phiên này.

Trong `/chat` và các vòng review, Codex dùng sandbox read-only, agy dùng plan
và chỉ dẫn chỉ đọc. Terminal chỉ theo dõi các phiên AI do nó mở; việc đọc/sửa
thật được thực hiện bằng các tool của CLI và hiển thị trong luồng sự kiện.

Mở cuộc trao đổi minh họa thật về code quỷ hiện tại:

```bash
python3 tools/agent_terminal.py --demo
```

Thêm `--headless` để xuất sự kiện trực tiếp ra terminal thông thường. Nhật
ký công khai mỗi phiên lưu riêng trong `.godot/agent-room/terminal-*.jsonl`.
Công cụ dùng Python/curses có sẵn, không cần dependency mới.

### Trang web chỉ xem

Mở trang theo dõi trên máy bằng Python có sẵn, không cần cài thư viện:

```bash
python3 tools/agent_room.py serve
```

Truy cập `http://127.0.0.1:8765`. Trang hiển thị chủ đề, trạng thái và các
thông điệp công khai, cập nhật mỗi giây, có nút sao chép cuộc trao đổi. Chỉ
phục vụ trên localhost; trang chỉ xem và không cung cấp API chạy lệnh hoặc
sửa dự án. File dữ liệu và lịch sử nằm trong `.godot/agent-room/`, được Git bỏ qua.

Codex hiện tại điều phối các lượt gọi `agy`, đọc phản hồi rồi gửi phản biện.
Chỉ chuyển phần ngữ cảnh liên quan, giới hạn số lượt cho từng việc; giữ việc
duyệt asset trong cuộc chat với người dùng. Trang không tự chạy agent nền.
Không đưa suy luận nội bộ, log CLI thô, credential hoặc toàn bộ lịch sử chat
lên trang. Người điều phối chỉ đăng thông điệp và kết quả công khai đã đọc lại.

Các lệnh cập nhật phòng, chạy lần lượt bởi người điều phối:

```bash
python3 tools/agent_room.py start 'Chủ đề cần thảo luận'
python3 tools/agent_room.py post --speaker Codex --file /tmp/codex-message.txt
python3 tools/agent_room.py status 'Gemini đang phản hồi'
python3 tools/agent_room.py post --speaker Gemini --file /tmp/gemini-message.txt
```

Lệnh `start` lưu bản hội thoại trước thành file lịch sử trước khi mở chủ đề mới.
Nhấn Ctrl+C ở terminal chạy server để dừng trang; cổng mặc định đổi được bằng
`serve --port 8766`.

## Chỉnh sprite bằng Aseprite

Máy phát triển dùng Aseprite **1.3.18.7** tự biên dịch từ
[mã nguồn chính thức](https://github.com/aseprite/aseprite/releases/tag/v1.3.18.7),
với Skia `m124-08a5439a6b`, cấu hình Release, Clang và Make. Bản cài nằm ở
`~/.local/opt/aseprite-1.3.18.7/`, lệnh `aseprite` trong `~/.local/bin/`.
Gói nguồn này hiển thị phiên bản `1.3.18.7-dev` khi tự build; bản cài khoảng
31 MiB gồm thông tin build, không tính các thư viện hệ thống đã có.

```bash
aseprite --version
aseprite assets/characters/knight_run_diagonal.png
```

Giữ file nguồn có layer và timeline (`.aseprite`) trong `art_source/` khi chỉnh
animation, rồi xuất PNG sang `assets/characters/` để Godot dùng. Aseprite là
công cụ biên tập; người chơi chỉ cần Godot/bản game đã đóng gói. File thực thi,
mã nguồn và thư mục build Aseprite được giữ ngoài repository.

## Tạo sprite bằng Agent Sprite Forge

Máy phát triển đã cài năm skill của Agent Sprite Forge cho Codex, cùng môi
trường Python riêng. Dùng để chuẩn bị tư thế, xử lý frame, bảng màu và xuất
animation. Xem [hướng dẫn sử dụng và cài lại](docs/SPRITE_FORGE.md).
Asset mới vẫn được chuẩn bị trong `art_source/proposals/` và chờ duyệt.

## Chỉnh kiến trúc bằng Blender

Mở `art_source/temple_architecture.blend` trong Blender: scene **Temple column**
chứa cột đá có rãnh dọc; scene **Sanctum arch** chứa cửa vòm ghép đá.
Game dùng hai file `.glb` trong `assets/models/`, không cần mở Blender khi chạy.

Dựng lại model từ script bằng Blender 5.3.1 đã có trên máy:

```bash
blender --background --factory-startup --python-exit-code 1 --python tools/build_architecture.py
godot --headless --editor --path . --import
```

Lệnh này dựng lại cả `.blend` và hai `.glb` từ script. Nếu sửa file `.blend`
trực tiếp, xuất riêng từng scene sang `.glb` tương ứng với **Active Scene**
và **Selected Objects**. Giữ tên vật liệu `CarvedStone`, `Masonry`, `AgedBronze`
để Godot áp lại vật liệu dùng chung khi import.

Thư mục `art_source/` có `.gdignore` để Godot không tự nhập file `.blend`.
Các khối CSG trong scene cột/cửa vòm được ẩn và giữ làm va chạm; phần hiển thị
dùng model `.glb`.

Thành phố có nguồn `art_source/city.blend` với tám scene model riêng. Dựng lại
model và bố cục thành phố bằng công cụ đã có:

```bash
blender --background --factory-startup --python-exit-code 1 --python tools/build_city.py
python3 tools/build_city_scene.py
godot --headless --editor --path . --import
```

`scenes/city.tscn` chỉnh được trực tiếp trong Godot. Lệnh dựng scene sẽ ghi đè
bố cục đó từ script; khi cần giữ thay đổi lâu dài, cập nhật script tương ứng.
Giữ tên vật liệu `CityStone`, `WarmPlaster`, `BlueSlate`, `WindowGlow` để bộ
import gán đúng vật liệu đá, tường, mái và cửa sổ điều khiển theo giờ.

Bộ kiến trúc ven kênh theo concept mới đã duyệt có nguồn riêng
`art_source/city_terraced.blend`: nhà hai tầng, cầu vòm cong, cầu thang, đèn
và lan can đá–sắt. Xuất riêng bộ này bằng lệnh dưới, rồi dựng lại scene và
import như trên; lệnh không ghi đè model của bộ cũ.

```bash
blender --background --factory-startup --python-exit-code 1 --python tools/build_city.py -- --terraced-kit
```

Cây tán rộng quảng trường (`broadleaf_tree`) có thể xuất riêng bằng cờ `--broadleaf`
với bồn đá bát giác, thân vỏ cây pixel và tán lá thẻ alpha-cutout 3 tầng:

```bash
blender --background --factory-startup --python-exit-code 1 --python tools/build_city.py -- --broadleaf
```

Bộ cây bách, bồn hoa tím/kem và cây dừa xuất riêng bằng cờ `--foliage-kit`:

```bash
blender --background --factory-startup --python-exit-code 1 --python tools/build_city.py -- --foliage-kit
```

Vật liệu đá dùng lại texture hiện có, gỗ dùng albedo tạo bằng imagegen;
nguồn thiết kế và prompt nằm trong `art_source/city_style/terraced/`.
Cầu có collider chia theo độ cong, cầu thang dùng ramp. Camera nhìn chéo
để đọc mặt bên kiến trúc; nút di chuyển vẫn tính theo hướng màn hình.

## Cấu trúc

- `scenes/octopath_city.tscn`: thành phố khởi động với bố cục New Delsta đã duyệt.
- `scripts/octopath_city.gd`, `scripts/octopath_map.gd`: tải map, camera, đặt lại và đi/đến đền.
- `assets/data/octopath_city.json`: manifest runtime từ proposal v6 đã duyệt.
- `scenes/city.tscn`: thành phố Bình Minh cũ, cầu/kênh và chu kỳ ngày đêm.
- `scenes/main.tscn`: khu đền, camera, ánh sáng và giao diện.
- `scenes/player.tscn`: hình dáng và va chạm của nhân vật.
- `scenes/enemy.tscn`: sprite, va chạm và phản hồi trúng đòn của quỷ tro.
- `scenes/column.tscn`, `scenes/brazier.tscn`: cột và chậu lửa dùng lại trong phòng.
- `scenes/archway.tscn`: khung cửa vòm của hậu điện.
- `assets/characters/`: sprite sheet và animation nhân vật.
- `assets/characters/ash_wraith_frames.tres`: animation quỷ tro theo trạng thái AI.
- `art_source/ash_wraith/`: nguồn Aseprite, prompt và metadata của bộ quỷ đã duyệt.
- `assets/materials/`: texture đá và vật liệu dùng chung.
- `assets/models/`: cột và cửa vòm `.glb` xuất từ Blender.
- `art_source/temple_architecture.blend`: nguồn kiến trúc chỉnh sửa được.
- `tools/build_architecture.py`: dựng và xuất model qua Blender CLI.
- `art_source/city.blend`, `assets/models/city/`: nguồn và tám model thành phố.
- `tools/build_city.py`, `tools/build_city_scene.py`: dựng model và bố cục thành phố.
- `assets/ART.md`: nguồn asset và prompt tạo hình ảnh.
- `docs/STYLE_GUIDE.md`: quan sát từ video Ash of Light và hướng chỉnh hình ảnh.
- `scripts/player.gd`: di chuyển, lăn né, animation và vùng sát thương của đòn chém.
- `scripts/enemy.gd`: phát hiện/đuổi/quay về, báo đòn, sát thương và phản hồi trúng đòn.
- `scripts/import_architecture.gd`: gán vật liệu Godot cho model sau khi import.
- `scripts/main.gd`: camera, tương tác đài lửa, đặt lại nhân vật và thoát game.
- `scripts/city.gd`: camera thành phố, đồng hồ HUD và chuyển vào đền.
- `scripts/world_clock.gd`: đồng hồ dùng chung, phím N/P và chu kỳ 8 phút.
- `scripts/city_lighting.gd`: nắng, trăng, bầu trời, sương, đèn phố và cửa sổ.
- `tests/smoke_test.gd`: kiểm tra di chuyển, animation, camera, va chạm và thao tác đặt lại.
- `tests/combat_test.gd`: kiểm tra chuột trái, tầm đánh, hướng chém, vật cản, hồi đòn và quái chết.
- `tests/architecture_test.gd`: kiểm tra tỷ lệ model, vật liệu và va chạm kiến trúc.
- `tests/dodge_test.gd`: kiểm tra Ctrl, hướng/tầm lăn, hồi chiêu, va chạm và ngắt chém.

Giữ các file `.uid` trong Git; thư mục cache `.godot/` được bỏ qua.
