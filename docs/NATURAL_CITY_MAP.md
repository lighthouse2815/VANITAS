# Map thành phố và địa hình tự nhiên

Hậu cảnh rừng, hiệu ứng không khí và khung hình hiện tại: [CITY_ATMOSPHERE.md](CITY_ATMOSPHERE.md).

**ĐÃ TÍCH HỢP** — người dùng yêu cầu triển khai trực tiếp, “ko can duyet”
ngày 30/12/2026. Runtime tải asset từ `assets/`, không phụ thuộc proposal.
Nguồn và prompt: [`art_source/city_style/natural_map/`](../art_source/city_style/natural_map/README.md).

Yêu cầu: núi/vách đá có khối tự nhiên theo bộ ảnh tham khảo, hoàn thiện phần
rìa map và quay mặt tiền các căn nhà về camera. Phần quay nhà đã áp dụng
trong scene và generator, commit `48e05e0`. Thiết kế địa hình tiếp tục theo
[nghiên cứu ảnh tham khảo](REFERENCE_STUDY_2026-12-30.md).

Phần trung tâm/khu nhà/chợ đã được bố trí lại bằng asset Octopath; xem
[bản thiết kế mới](OCTOPATH_TOWN_REDESIGN.md). Tài liệu này giữ mô tả địa hình
và đường ngoại vi; vị trí nhà/quầy cũ không còn là bố cục hiện tại.

## Bố cục toàn map

Đơn vị là mét của Godot, X sang đông, Y lên trên, Z về phía camera. Bố cục
chính nằm trong X ±62, Z −58…54; địa hình nền trải rộng 300 × 300 m để vùng
đệm còn tiếp tục ngoài khung chơi. Camera bám theo cao độ mặt đất và mở
giới hạn ra X ±105, Z −110…105 để đi vào ngoại vi. Bờ biển/dốc và suối tạo
ranh giới tự nhiên; rơi xuống nước vẫn đưa nhân vật về quảng trường.

| Khu vực | Bố cục và tuyến tiếp cận |
| --- | --- |
| Trung tâm | Giữ đài phun, quảng trường, chợ, hai cầu qua kênh và điểm xuất phát. Mặt tiền nhà hướng +Z, yaw 0°, cùng hướng nhìn camera. |
| Phía bắc | Nhà thờ trên sân cao 13,08 m, hai tuyến thang đã có. Vách đá liền khối nằm hai bên; giữ khoảng rỗng dưới vòm/trụ và trục nhìn chính. Dãy núi tiếp tục phía sau. |
| Phía tây | Đường vòng từ cầu tây qua bìa rừng, sườn đồi và trở về khu nhà phía nam; có nhánh đi lên chân núi. |
| Phía đông | Suối từ sườn núi, qua thác cạnh sân rồi men theo vườn phía đông, nhập kênh và chảy xuống đông nam. Cầu tái sử dụng nối đường qua suối. Dịch hai nhà để nhường dòng nước. |
| Phía nam | Đại lộ thu hẹp thành đường đất vào đồi cây; tránh kết thúc bằng một mép sàn thẳng. |
| Vùng đệm | Bờ dốc, rừng, đá và mặt nước xa thay thế nền hộp cùng tường biên chữ nhật. |

Các tuyến đường mòn dùng đường cong, biên mềm và cùng bề mặt địa hình.
Nguồn nước, đoạn nhập kênh có mặt nước tròn; cửa suối nối vùng nước xa.
Không đặt cây trên đường, lòng suối hoặc các dốc quá lớn. Cây trong phần
địa hình nâng cao được đặt lại chân theo mặt đất.

## Hình khối, vật liệu và ánh sáng

Địa hình dựng bằng Blender và công cụ noise có sẵn, không thêm dependency.
Vách đá dùng hình khối liên tục cùng vài khối đá góc cạnh cắm vào nền;
không xếp các trụ tròn có nắp phẳng. Texture đá xám và cỏ màu dịu tạo bằng
imagegen, lưu prompt cùng nguồn. Texture đất tái sử dụng từ proposal cũ.
Đá trộn theo độ dốc bằng triplanar để giảm kéo giãn trên mặt đứng; đường
mòn lưu trong vertex color để không phải dò toàn tuyến trong mỗi pixel.

Nhân vật vẫn dùng sprite pixel và vùng hậu kỳ giữ nét đã có. Camera chơi
giữ pitch −25°, yaw 0°, FOV mặc định 18°. Ánh sáng dùng hệ ngày/đêm hiện tại;
ảnh so sánh chụp lúc 15:36, ảnh đêm lúc 21:00. Ảnh nhìn từ trên phục vụ đọc
bố cục, tắt sương và HUD; khác góc chơi bình thường.

## Chạy và dựng lại

```bash
blender --background --factory-startup --python-exit-code 1 --python tools/build_natural_city.py
python3 tools/build_city_scene.py
godot --headless --editor --path . --import
godot --path .
```

WASD di chuyển, Shift chạy, cuộn chuột zoom, R về quảng trường. E trước cửa
nhà thờ vào đền, trở về vẫn tải map mới qua scene thành phố chính.
`layout.json` trong thư mục nguồn giữ mốc và tuyến đường;
`art_source/natural_city_geometry.json` lưu cao độ, vị trí cây và dòng nước.

Địa hình có collider trimesh mặt đất khô/đá lẻ và collider thân cây, dùng
lại collider cầu/thang. Đã khớp đầu dốc cầu thang vào mép trước chiếu nghỉ,
tránh mặt đứng sàn chặn nhân vật. Các lòng suối được khoét sau khi dựng
toàn bộ bờ để đoạn nhập kênh không tạo gờ đất ngăn dòng nước.
SurfaceTool ghép cây theo vật liệu; MultiMesh chia
cụm 24 m để Godot bỏ qua rừng ngoài khung nhìn. Buffer cây tạo lúc chạy vì
import headless không giữ được buffer MultiMesh.

## Ảnh runtime và phạm vi kiểm tra

- [Toàn cảnh](screenshots/natural-map/overview.png).
- [Vách đá và thác](screenshots/natural-map/east-cliffs.png).
- [Đường rừng](screenshots/natural-map/forest.png).
- [Cầu và vườn đông](screenshots/natural-map/east-garden.png).
- [Đường nam](screenshots/natural-map/south-edge.png).
- [Ban đêm](screenshots/natural-map/night.png).

Ảnh là viewport Godot 1280 × 800 của scene runtime, không sửa bằng imagegen.
Đã kiểm tra cú pháp, import và xem các khu vực qua renderer Compatibility.
Đã điều khiển nhân vật đi trên đường rừng, qua cầu vườn đông và đi từ chân
thang lên sân cao 13,08 m; nhân vật chạm sàn ở các đoạn kiểm tra.
Đã bấm E ở cửa nhà thờ và xác nhận vào Đền Tro trong cửa sổ game.
Không viết/chạy test tự động. Chưa rà từng điểm va chạm trên toàn 300 × 300 m
hay đo hiệu năng trên nhiều thiết bị.
