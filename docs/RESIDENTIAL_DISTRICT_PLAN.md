# Thiết kế khu dân cư mới

Trạng thái: **CHỜ NGƯỜI DÙNG DUYỆT BỘ HÌNH V3**. Hướng hiện tại là
**trung cổ, cổ điển, ánh sáng ban ngày trung tính**, theo yêu cầu bỏ không
khí u tối. Giữ sáu thiết kế kiến trúc riêng biệt. Chốt hướng thẩm mỹ chưa
đồng nghĩa duyệt ảnh, model hoặc map để tích hợp.

Đây là thiết kế kiến trúc và bố cục, chưa thay map, model hoặc vật liệu trong
game. Bản xem trước và prompt v3 nằm tại
`art_source/proposals/residential-classical-day-v3/`; không commit bộ hình
chờ duyệt theo `AGENTS.md`. Giữ proposal v1/v2 riêng với trạng thái tương ứng.
Proposal v3 có ảnh PNG, prompt, metadata và `REVIEW.md` ghi rõ
**CHỜ NGƯỜI DÙNG DUYỆT**; không có HTML xem trước. Không xóa hoặc ghi đè
ảnh proposal cũ; ghi chú trạng thái được cập nhật trong metadata/review.

## Yêu cầu đã chốt

- Mỗi nhà có phong cách kiến trúc riêng. Không dùng lại một model rồi đổi
  màu, đảo chiều, đổi mái hoặc đổi vài đạo cụ để tính thành căn khác.
- Mỗi lô có nhà ở, sân vườn, ranh giới, cổng, đường tới cửa và đồ sinh hoạt.
- Đường chính, ngõ và đường trong sân có thứ bậc rõ; tất cả cổng nối tới
  mạng đường. Không để đồ trang trí, bồn cây hoặc hàng rào bịt tuyến đi.
- Giữ cách thể hiện HD-2D: khối kiến trúc 3D kết hợp bề mặt pixel vẽ tay,
  sprite nhân vật hiện tại, cùng mật độ pixel và hướng ánh sáng.
- Cùng thuộc một thị trấn châu Âu trung cổ: vật liệu đá/gỗ/gạch tự nhiên,
  mái phong hóa, ánh sáng ban ngày trung tính, màu sắc tiết chế. Bóng râm
  vẫn thấy chi tiết mặt đường và chân nhân vật. Không phủ xanh đen kiểu
  đêm, sương u ám hoặc vàng cam hoàng hôn lên toàn cảnh. Không dùng sân hoa
  dày đặc hay ghép nhà từ nhiều vùng văn hóa thiếu ăn nhập để tạo khác biệt.

## Sáu căn nhà, sáu ngôn ngữ kiến trúc

| Mã | Kiến trúc và hình khối | Mái / mặt đứng | Ranh giới và sinh hoạt riêng |
| --- | --- | --- | --- |
| H01 | Nhà Gothic đá hai tầng hẹp, tháp thang bát giác phụ | Mái phiến xanh đen dốc, cửa vòm nhọn và khung đá sâu | Rào sắt trên chân đá thấp, luống thảo mộc, cây lê giàn, hộc củi, chậu giặt đá |
| H02 | Nhà gỗ nhô tầng, thân trên rộng lệch và hiên lõm | Mái ván gỗ giao lệch; khung sồi đen, ô vữa ngà xám, cửa chữ nhật | Rào ván gỗ sẫm, vườn cải/hành, dây phơi bên hông, chậu giặt, củi và chổi |
| H03 | Nhà Romanesque đá một tầng dài và thấp | Mái ngói cong dạng vòm thấp; đá hộc xám cát, cửa vòm tròn sâu | Tường đá xếp khô, cổng gỗ, giếng sân bên, thảo mộc, chum và xe kéo nhỏ |
| H04 | Nhà gạch Flemish hẹp ba tầng, đầu hồi bậc | Gạch đỏ nâu cũ, đai đá nhạt, cửa sổ thẳng; mái khuất sau đầu hồi | Tường/trụ gạch thấp, cổng sắt, sân lát xương cá, vườn rau bên hông, cây giàn, ghế, thùng nước, cửa hầm đóng |
| H05 | Tháp canh tròn hai tầng chuyển thành nhà ở | Mái bằng có tường chắn răng thấp; đá hộc sẫm, chái bếp gỗ nhỏ | Tường đá thấp, sân bán nguyệt, máng nước, táo thấp, vườn rau, giỏ và lưới cất gọn |
| H06 | Nhà dài nông thôn một tầng, hiên làm việc bên đầu nhà | Mái rạ cũ đầu hông tròn, phủ thấp; vách đất xám nâu | Rào cành đan, luống cải/hành, chỗ chứa và bổ củi, giỏ, xô và bó thảo mộc |

Sự đồng nhất nằm ở cách vẽ, tỷ lệ người/cửa/đồ dùng, ánh sáng và mức chi tiết;
không ép các căn về cùng bộ mái hoặc mặt tiền. Nhà ở phải đọc được qua hiên,
cửa, chỗ phơi/giặt, làm vườn và cất đồ; tránh biến cả khu thành dãy cửa hàng.

## Bố cục khu phố

Phạm vi dự kiến khoảng 100 × 100 m. Trong Godot: phía đông là X dương,
phía bắc là Z âm. Giữ camera gameplay nhìn từ nam về bắc, yaw 0°, pitch
-25° như cấu hình hiện tại; ảnh toàn khu nhìn cao hơn để duyệt bố cục.
Đây là kích thước thiết kế để dựng sau khi duyệt, chưa phải số đo đã kiểm
chứng trong runtime.

- Một trục đường chính bắc–nam rộng khoảng 5 m nối hai cửa ra khu vực.
- Ở giữa là sân chung nhỏ, giếng và ghế ở rìa; giữ tuyến chính thông suốt,
  không đặt giếng giữa phần đường đang đi hoặc biến sân thành vườn hoa lớn.
- Hai vòng ngõ phía tây và đông rộng khoảng 3 m cùng nối đường chính ở
  hai đầu. Người chơi có thể đi vòng thay vì buộc quay về ngõ cụt.
- Đường riêng từ cổng đến cửa rộng ít nhất 1,8 m; cổng có khoảng mở thông
  thủy ít nhất 1,8 m. Đây là khoảng trống sử dụng, không tính cả trụ cổng.
- Đường phụ tới giếng, củi hoặc vườn rộng ít nhất 1,2 m. Cánh cổng mở áp
  rào, không lấn khoảng thông thủy hoặc quét qua đường công cộng.
- Chân tường, bậc, gốc cây và đạo cụ giữ ngoài phần đường thông thủy.
  Dây phơi và giàn cây nằm trong sân bên, không bắc qua đường người đi.
- Phân biệt vật liệu: đường chính đá cuội xám sáng vừa, ngõ đá nhỏ lẫn đất,
  lối sân phiến đá hoặc gạch theo từng căn. Mép đường sáng hơn đất/cỏ và
  chân rào; đèn dẫn đường đặt tại cửa khu, chỗ rẽ và sân chung để đọc được
  đường khi đồng hồ hiện tại chuyển sang tối. Ảnh duyệt v3 là cảnh ban ngày.

| Dải vị trí | Phía tây | Phía đông |
| --- | --- | --- |
| Bắc | H01 — nhà Gothic đá | H04 — nhà gạch đầu hồi bậc |
| Giữa | H02 — nhà gỗ nhô tầng | H05 — nhà tháp tròn |
| Nam | H03 — nhà đá Romanesque thấp | H06 — nhà dài mái rạ |

Hai ngõ chạy phía trong, giữa trục chính và các lô, không bao quanh sau
lưng nhà. Mỗi lô có nhánh ngắn từ ngõ tới cổng ở cạnh trước/nam; cửa chính
cũng nhìn về nam để camera thấy mặt tiền. Không xoay nguyên căn sang đông
hoặc tây chỉ để hướng cửa thẳng về ngõ. Khi dựng, chừa khoảng lùi phía
trước và điều chỉnh lô để mái không che nhánh vào cổng. Xếp nhà thấp H03,
H06 ở phía nam, nhà cao H01, H04 phía bắc để hạn chế che khuất.

Giữ cây lớn ở mép/sau lô; phần đặc của hàng rào tiền cảnh cao tối đa khoảng
0,65 m, phần cao hơn nếu có phải thưa để thấy chân nhân vật. Không thêm
sông, cầu hoặc bậc cao vào mạng đường của phương án này khi chưa cần thiết.
Đầu bắc dự kiến nối tuyến lên đền, đầu nam là lối vào khu dân cư; vị trí
chuyển cảnh và spawn sẽ đối chiếu với `city.tscn` khi dựng, chưa đổi hiện tại.

## Quy trình đưa vào game sau khi duyệt

1. Chốt silhouette, bố cục từng lô và toàn khu qua ảnh proposal. Ảnh concept
   chưa phải texture UV, spritesheet, file Blender hoặc model GLB dùng được.
2. Dựng mỗi căn trong Blender với mesh riêng cho hình khối lớn; chuẩn bị
   texture pixel cho mái, tường, cửa và chi tiết nhỏ. Không dán nguyên ảnh
   concept lên một tấm phẳng để thay cả ngôi nhà.
3. Tái sử dụng pipeline xuất GLB và import vật liệu hiện có; chuẩn bị cảnh
   xem trước riêng trước khi thay `scenes/city.tscn`. Giữ luồng vào đền và
   đồng hồ ngày đêm đang dùng; không đổi kiến trúc gameplay vì thay cảnh.
4. Ghép các collider primitive cho nhà và ranh giới; chừa khoang hiên H02,
   dùng các đoạn riêng cho tháp/chái H01 và H05 để không bít sân. Lối cổng
   để hở đúng hình nhìn thấy. Bậc vào hiên dùng ramp phù hợp controller.
   Capsule nhân vật hiện tại cao 1,6 m, bán kính 0,32 m; tỷ lệ cửa và hiên
   cần xem cạnh sprite thật, không chỉ dựa vào kích thước canvas ảnh.
5. Xem trực tiếp trong Godot: đường chính → từng cổng → cửa, toàn bộ vòng
   ngõ, va chạm, góc camera và khả năng đọc đường vào buổi tối. Import/build
   theo `AGENTS.md`; chỉ chạy hoặc thêm test tự động khi người dùng yêu cầu.
6. Chỉ tích hợp và commit/push bộ asset khi người dùng duyệt rõ ràng trong
   cuộc chat chính. Không đưa các model runtime đang có thay đổi ngoài phạm
   vi vào commit thiết kế này.

Không bao gồm nội thất, AI cư dân, mua bán hay hệ thống trồng trọt ở giai
đoạn thiết kế ngoại cảnh này. Đồ sinh hoạt và sân vườn tạo cảm giác có người
ở; ảnh có người minh họa không đồng nghĩa đã có NPC trong game.
