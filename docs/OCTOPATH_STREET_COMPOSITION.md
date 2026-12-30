# Phố ven kênh và sân giếng theo tham khảo Octopath II

Bố cục này phát triển từ [CITY_LIFE.md](CITY_LIFE.md), dùng lại bộ 33 prefab
đã tích hợp, với 171 lần bố trí trong scene. Không chép nguyên map hay đưa hình tham khảo bên ngoài vào runtime.

## Tham khảo và áp dụng

Ảnh [phố New Delsta](https://gamemad.com/guide/233793) cho thấy nhịp nhà sát nhau,
chiều cao xen kẽ, ngõ mở ra sân nhỏ, đồ hàng sát mặt tiền và ánh cửa sổ ấm
trên nền đêm lạnh. Bản VANITAS áp dụng các nguyên tắc này:

- Hai cụm phố ven kênh với mặt tiền lệch nhẹ thay cho từng căn đứng trong ô cỏ
  đều nhau. Có 25 công trình, gồm 24 nhà/cửa hiệu và một tháp đồng hồ.
- Sân giếng chen giữa dãy nhà phía tây, có ghế, cây và đèn; ngõ nối hai phố
  ngang. Các cụm hàng giao, giỏ bánh/rau, thùng và xe hàng nằm sát mép mặt tiền.
- 33 tuyến/đoạn lát, bề rộng vỉa hè theo từng tuyến; ngõ và đường vào nhà nhỏ
  hơn đại lộ. Sân/ngõ lát phiến đá xen đường đá cuội. Các lớp lát lệch cao độ
  để tránh tranh mặt tại chỗ giao giữa đường và lối vào nhà.
- Hoa bám theo độ sâu thật của từng prefab. Cây và đèn được dịch theo bố cục
  mới, giữ cầu, kênh, chợ, vườn và đường lên nhà thờ.
- Ánh cửa sổ dùng vùng cửa sổ trong kênh B đảo của texture mask cục bộ có sẵn;
  lớp sáng cộng chạy theo WorldClock. Không tạo texture mới hoặc sửa atlas gốc.
  Ánh nền đêm được nâng nhẹ để đọc rõ đường và mái nhà.
- Nhà nằm giữa camera và thân nhân vật mờ dần bằng alpha blending của
  StandardMaterial3D, rồi trở về vật liệu ban đầu khi hết che. Bản sao material
  thuộc riêng từng instance, collider vẫn giữ nguyên. Phạm vi áp dụng là
  các công trình phố trong layout, không phải toàn bộ cảnh quan/cây/nhà thờ.

## Nguồn dựng

`assets/data/city_blocks.json` chứa vị trí nhà, đường và đồ trang trí.
`sidewalk_width` là chiều rộng mỗi bên; `surface` chọn cobbles/flagstones.
Thiếu hai trường này vẫn giữ mặc định của các layout trước.

Dựng lại đường/scene theo [CITY_BLOCKS.md](CITY_BLOCKS.md). Khi đổi mesh hoặc
transform công trình lúc chạy, cần nạp lại scene để tính lại bounds che khuất;
nhà phố hiện là cảnh quan tĩnh. Không thay các GLB có sửa riêng của người dùng,
không đổi nhân vật, combat hoặc camera điều khiển.

## Kiểm tra và giới hạn

Ảnh bên dưới lấy từ viewport Godot ở camera chơi, cùng toàn cảnh bố cục.
Đã kiểm tra cú pháp generator, import dự án và render ngày/đêm bằng Compatibility.
Không chạy bộ test tự động. Chưa rà hết mọi góc chạy/lăn/nhảy và chưa đo FPS
trên nhiều thiết bị. Cửa hàng vẫn là cảnh quan, chưa có nội thất hoặc mua bán.

- [Phố ban ngày](screenshots/street-composition/canal-street.png).
- [Sân giếng ban đêm](screenshots/street-composition/well-night.png).
- [Nhà mờ khi che nhân vật](screenshots/street-composition/occlusion.png).
- [Toàn cảnh](screenshots/street-composition/overview.png).
