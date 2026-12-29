# Nghiên cứu bộ ảnh tham khảo ngày 30/12/2026

## Nguồn và phạm vi

Người dùng cung cấp `My Documents [30-12-2026 05_09].zip`, gồm **18 ảnh JPEG**,
mỗi ảnh 1440 × 3200 px. Đã mở xem trực tiếp cả 18 ảnh. Đây là ảnh chụp màn
hình điện thoại; khung gameplay nằm ở giữa, xấp xỉ 1440 × 810 px. Khi so tỷ lệ
nhân vật hoặc bố cục, chỉ tính vùng gameplay, bỏ giao diện điện thoại và ứng dụng.

17 ảnh về thành phố, cầu, cầu thang và sân nhà thờ; một ảnh rừng/thác. Có
những cặp gần trùng khung hình. Các ảnh không phải chuỗi frame đầy đủ, nên
không dùng để đo chuyển động camera, nhịp animation hay cơ chế đổi ngày đêm.
Số giờ hiển thị trong game chỉ giúp nhận diện ảnh, không quy đổi trực tiếp
thành giờ chiếu sáng trong VANITAS.

## Danh mục đã xem

Thứ tự theo danh sách bên trong ZIP; tên file cho phép đối chiếu lại bản gốc.

| ID | File trong ZIP | Nội dung dùng làm tham khảo |
| --- | --- | --- |
| 01 | `23aebf44c31f4041190e18.jpg` | Rừng, đường đất, thang gỗ, vách đá và thác hai tầng ban ngày |
| 02 | `3836de56a20d2153781c17.jpg` | Hai nhà cạnh kênh, cầu thang giữa, mái xanh và cửa sổ sáng buổi tối |
| 03 | `40f9336d4f36cc68952716.jpg` | Đường hẹp, vườn rào và tường vòm tiền cảnh dưới nắng ấm |
| 04 | `a645d2d1ae8a2dd4749b15.jpg` | Sân nhà thờ bán nguyệt chính diện, móng/trụ cao và thác bên phải |
| 05 | `0bf512726e29ed77b43814.jpg` | Nhà nhỏ, quầy chợ, kênh nước và hệ vòm phía trước |
| 06 | `cd2bd7acabf728a971e613.jpg` | Quảng trường đài phun, bậc vòng cung, lan can và sàn đa giác |
| 07 | `83ed966aea31696f302012.jpg` | Chợ cạnh nhà thờ, ranh giới quảng trường với đường đá cuội |
| 08 | `1d85698e16d5958bccc411.jpg` | Vườn nhỏ, tường và cổng có chiều sâu; một phần nhân vật bị che |
| 09 | `9951f25a8d010e5f571010.jpg` | Nhà hai mái, giếng, vườn và các nhánh đường/kênh |
| 10 | `9a0766b11aea99b4c0fb9.jpg` | Nhà thờ nhỏ, cửa gỗ, khung vòm, phiến đá lớn và quầy chợ |
| 11 | `e35f12e96eb2edecb4a38.jpg` | Cầu thang dài có thảm đỏ, chiếu nghỉ và vách đá cao |
| 12 | `f33f60331f689c36c5797.jpg` | Cầu hẹp qua vực, nhiều tầng vách đá và phân lớp mờ/rõ |
| 13 | `6f8cfa8085db06855fca6.jpg` | Mép trái sân nhà thờ, bậc ngang, tượng, cây bách và móng |
| 14 | `161e438e3fd5bc8be5c45.jpg` | Cầu thang chéo, chân tường đá và vùng cây/cỏ buổi tối |
| 15 | `0e43fbb287e904b75df84.jpg` | Gần trùng sân nhà thờ ở ảnh 04 |
| 16 | `1945f0b48cef0fb156fe3.jpg` | Mép phải sân nhà thờ, nhân vật cạnh lan can và thác nhiều tầng |
| 17 | `969c108a6fd1ec8fb5c02.jpg` | Cầu qua vực buổi tối, sân nghỉ và tinh thể xanh |
| 18 | `93372b21547ad7248e6b1.jpg` | Gần trùng hai nhà cạnh kênh ở ảnh 02 |

## Kết luận về cách dựng

**Hướng phù hợp là cảnh 3D cách điệu tương đối mượt kết hợp sprite pixel 2D.**
Nhà, cầu thang, lan can, vòm và vách đá có các mặt trên/bên cùng chiều sâu
nhất quán. Các góc sân ở 04, 13 và 16 củng cố nhận định cảnh có hình khối 3D.
Nhân vật và NPC có viền bậc pixel, mảng màu gọn và silhouette phẳng hơn cảnh.
Đây là bằng chứng thị giác, chưa xác minh engine, cách tạo sprite hoặc cấu
trúc mesh của game gốc. Tán cây và thác vẫn có thể dùng mặt phẳng/ảnh ghép.

### Camera, tỷ lệ và phân lớp

- Camera nhìn xuống vừa phải, gần trục mặt tiền ở nhiều khu phố. Ảnh 14
  còn cho thấy cầu thang chạy chéo trong cùng ngôn ngữ hình ảnh; không nên
  suy ra mọi vùng phải dùng cùng một góc bố cục.
- Các ảnh gợi cảm giác ít biến dạng phối cảnh. Chưa xác định được FOV,
  khoảng cách hoặc projection chính xác. Pitch -25°, yaw 0° đang có trong
  VANITAS là cấu hình thử, cần đánh giá cùng tỷ lệ công trình.
- Nhà dân có khối gọn, cửa/cửa sổ và mái dễ đọc. Nhà thờ lớn hơn rõ rệt;
  đèn và lan can đủ nhỏ để phân biệt tỷ lệ người với kiến trúc. Khi đối
  chiếu, dùng sprite người/NPC; thú cưỡi lớn không đại diện chiều cao người.
- Khung hình thường gồm vật tiền cảnh mềm, tuyến đi rõ và công trình/vách
  đá phía sau. Bậc, cầu, chiếu nghỉ và sân nâng tạo chiều sâu cả theo cao độ.
- Ảnh 08 cho thấy một phần nhân vật bị vật thể che. Chưa xác nhận có cơ chế
  làm mờ/tự ẩn vật che; cần giữ khả năng đọc người chơi khi áp dụng camera thấp.

### Vật liệu và kiến trúc

| Nhóm | Quan sát từ ảnh | Hướng áp dụng |
| --- | --- | --- |
| Đường phố | Đá cuội nhỏ xếp thành nhịp cong, có viền đá sáng; 05, 07, 09 | Tách vật liệu đường khỏi nền sân; để mạch nhỏ nhưng đọc thành mảng ở khoảng cách chơi |
| Quảng trường | Phiến đa giác lớn quanh đài nước, các vòng viền và bậc; 06–07 | Cần cả bố cục mặt sân và bậc hình học; thay texture đơn lẻ chưa tạo được hình quảng trường |
| Sân nhà thờ | Phiến chữ nhật dài, so le, mạch tiết chế; 04, 13, 16 | Dùng nhóm lát riêng, màu đá trung tính hơi ấm, cạnh có độ mòn nhẹ |
| Tường nhà | Chân đá, tầng vữa/khung gỗ, gờ cửa nổi, bồn hoa; 02, 05, 09 | Chi tiết lớn bằng model; độ sần nhỏ vừa đủ, tránh nhiễu tương phản cao phủ đều |
| Mái | Ngói xanh xám chia hàng đều, ô mái và ống khói; 02, 05 | Silhouette mái và nhịp ngói quan trọng hơn lượng nhiễu texture |
| Nhà thờ/lan can | Vòm nhọn, khung cửa lùi, chân cột, tượng và thanh lan can nhỏ; 04, 10, 13 | Giữ độ dày, khoảng hở và tỷ lệ trang trí; nền đá nhám, điểm kim loại chỉ xuất hiện cục bộ |
| Vách đá | Khối lớn chia dọc/ngang, khe sâu, các gờ có cỏ/rêu; 01, 12, 14, 17 | Dựng khối và tầng cao độ trước, thêm texture sau; không thay thể tích bằng normal map trên vách phẳng |
| Rừng/cỏ | Tán cây thành cụm, thân có khối, cỏ đặc xen đường đất trống; 01 | Phân cụm cao/thấp, giữ tuyến đường sạch; một ảnh chưa xác định được kỹ thuật dựng từng lá |
| Nước | Kênh có màu nền và gợn, thác là dải chảy mềm với bọt ở chân; 01, 02, 16 | Tách mặt nước, dòng thác và vùng bọt; giữ màu nước phản ứng với môi trường |

### Ánh sáng, bóng và độ mềm

- Ảnh phố chiều có nắng vàng hổ phách và bóng xanh tím. Màu gốc của đá vẫn
  phân biệt được với màu ánh sáng; không cần nhuộm mọi vật liệu thành cam.
- Ảnh 04/13/16 có bóng cây và đèn dài cùng hướng, vẫn thấy mạch đá trong
  vùng bóng. Dùng nắng xiên làm nguồn chính, ánh nền lạnh nhẹ để giữ chi tiết.
- Ảnh 02/14/17/18 dùng bảng màu xanh lạnh; cửa sổ sáng vàng ở 02/18 tạo
  tương phản. Ảnh không đủ xác định cường độ đèn hoặc năng lượng ambient.
- Vật sát nhau có vùng tối tiếp xúc, nhưng không thể xác định đó là AO
  vẽ vào texture, SSAO, bóng động hay ánh sáng bake chỉ từ ảnh chụp.
- Trong 03/05/06/07/12, tiền cảnh và hậu cảnh mờ khá mạnh trong khi vùng
  gần người chơi rõ hơn. Một số vật giữa ảnh cũng mờ theo lớp cảnh; chỉ
  làm mờ mép trên/dưới màn hình có thể chưa tái hiện được.
- Cảm giác này gần mô hình thu nhỏ có DOF/tilt-shift. Đây là mô tả kết quả,
  chưa xác nhận kỹ thuật gốc. Phải so ảnh rõ ở tuyến đi trước khi tăng blur.
- Có hạt sáng và ánh loang nhẹ ở vài cảnh. Phân biệt với mất nét/nén video
  trong bản chụp; không suy ra toàn bộ độ mềm đều là hậu kỳ có chủ đích.

## Khoảng cách với implementation hiện tại

Đối chiếu source hiện tại, không phải báo cáo render mới của lượt nghiên cứu này:

1. `tools/build_city_scene.py` vẫn dựng phần lớn mặt đất trên hai nền rộng;
   sân nhà thờ cao 1,08 m với móng hộp và lan can thẳng. Mẫu 04/16 có sân
   bán nguyệt, trụ cao và vực sâu. Chênh lệch bố cục này lớn hơn khác biệt FOV.
2. Đường, quảng trường và sân nhà thờ đang dùng chung `city_paving.tres`.
   Bộ mẫu có ít nhất ba nhịp lát khác nhau như bảng trên.
3. `hd2d_surface.gdshader` chia nấc màu và ánh sáng; hậu kỳ mặc định lấy mẫu
   2 px, chia 28 mức màu và dither. Đây là lựa chọn của VANITAS. Bộ ảnh chưa
   cung cấp bằng chứng cần pixel hóa toàn bộ cảnh ở cùng độ hạt với sprite.
4. `hd2d_post.gdshader` làm mờ theo tọa độ dọc màn hình, không đọc depth.
   Vì vậy vật xa nằm giữa màn hình chưa được phân lớp mờ như một số ảnh mẫu.
5. `city_lighting.gd` đã có nắng, ánh nền lạnh, cửa sổ/đèn và chuyển giờ.
   Nên căn chỉnh hệ hiện tại theo các khung đối chiếu, chưa có lý do đổi
   renderer hoặc thêm dependency từ bộ ảnh này.
6. Sprite hiện tại đã dùng `AnimatedSprite3D` billboard; có thể tiếp tục
   dùng hệ đó, cân lại tỷ lệ và độ rõ trong bóng khi cảnh được chỉnh.

## Thứ tự triển khai đề xuất

1. **Chốt một cụm sân nhà thờ làm mẫu:** dùng 04/15 cho bố cục chính,
   13 cho mép trái và 16 cho mép phải. Dựng bản đề xuất sân cong, trụ/móng,
   bậc và vách đá; tính cả lối đi, collider và điểm tương tác E.
2. **Tách ba nhóm lát:** đường đá cuội, quảng trường đa giác, sân chữ nhật.
   Giữ nguồn Blender/texture dùng lại được và tỷ lệ mạch đá nhất quán.
3. **Căn tỷ lệ nhà/cây/đèn:** dùng 02/18, 05 và 09. Giữ khoảng thoáng quanh
   nhân vật và kiểm tra vật che khi đi gần nhà/lan can.
4. **Căn ánh sáng rồi độ mềm:** so cùng vị trí ở chiều ấm và tối lạnh;
   đối chiếu chế độ Diorama HD đang có trước khi thay mức pixel hóa.
   Chỉ chọn cách làm mờ theo lớp/depth sau khi kiểm tra hỗ trợ renderer.
5. **Mở rộng ra rừng/thác:** dùng 01 cho đường đất, tầng địa hình và thác;
   dùng 12/14/17 cho nhịp vách đá và cầu. Một ảnh rừng đủ làm hướng đầu,
   chưa bao phủ mọi loại địa hình ngoài thành.

Asset mới/chỉnh sửa đi qua proposal và duyệt theo `AGENTS.md`. Lượt này
hoàn thành nghiên cứu và đối chiếu source; chưa đổi cảnh runtime, asset,
ánh sáng hoặc camera, chưa chạy game/build/test. Ảnh gốc giữ ngoài Git.
