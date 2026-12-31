# Hậu kỳ dùng track màu gốc — bản duyệt

**CHỜ NGƯỜI DÙNG DUYỆT**. Bản thành phố nằm tại
`art_source/proposals/walled-metropolis-v3/`. Không đổi layout hay shader của
map chính. Camera giữ cấu hình cố định 16:9 và không zoom.

## Đã triển khai

- `prepare_octopath_color_profile.py` đọc JSON UAssetAPI của
  `SeqSub_Color_City_A`, trích bốn track: WhiteTemp, BloomIntensity,
  ColorSaturation RGBA và ColorGammaShadows RGBA. Giữ mốc frame, giá trị và
  chế độ nội suy; từ chối dữ liệu thiếu, nhiều section, tangent có trọng số
  hoặc tangent khác 0 thay vì đoán kết quả.
- `octopath_color_reference.gd` đánh giá constant, linear và cubic với
  tangent bằng 0; cubic loại này tương đương smoothstep. Sau bộ điều khiển
  ánh sáng hiện có, controller nạp màu vào shader riêng của proposal.
- Shader `tools/octopath_material_templates/reference_post.gdshader` dùng
  saturation theo từng kênh, gamma vùng tối, white balance, bloom nhiều
  mức mipmap, vignette và blur tiền/hậu cảnh quanh vùng nhân vật nét.
- Builder chỉ chọn shader/controller này khi layout có `color_profile`.
  Layout không có trường đó tiếp tục dùng shader runtime hiện có.

## Quy đổi và giới hạn

Giá trị track lấy từ nguồn; **không đồng nghĩa thuật toán render giống
Unreal**. Các quyết định dưới đây là bản thích ứng cho Godot Compatibility:

- Gán mốc nguồn 0/200000/600000/400000 lần lượt cho sáng/trưa/chiều/đêm,
  chuyển theo WorldClock. Đây là lịch do dự án đặt, chưa tái hiện native
  TimeZone manager hay section blending của toàn sequence gốc.
- Bloom LDR dùng cường độ nguồn × 0,035 và threshold nguồn + 0,50.
  Exposure bias nhân 0,35 trước khi đổi sang hệ số sáng; vignette nhân 0,65.
- White balance dùng xấp xỉ Kelvin/RGB chuẩn hóa quanh 6500 K; không phải
  chromatic adaptation và filmic tonemapper Unreal.
- Gamma vùng tối áp dụng dưới ngưỡng luma 0,35; chưa chuyển đầy đủ các
  tham số shadow/midtone/highlight của Unreal.
- Blur dựa trên vị trí dọc màn hình và mipmap, không dựa trên depth buffer.
  Nhân vật có vùng giữ nét; vật thể cùng hàng màn hình có thể chưa mờ đúng
  theo khoảng cách. Đây chưa phải bokeh DOF vật lý của camera gốc.
- Chưa chuyển native LightStage, AO, material graph, LUT, light-function,
  lens flare, volumetric fog hay các track MPC/Character khác của game.

Không gọi những phần chưa chuyển là đã hoàn tất hoặc coi ảnh là khớp pixel
với Octopath. Bố cục thành phố vẫn là thiết kế riêng có tường thành.

## Tái dựng

Trong proposal mới, chuẩn bị layout/streets như bản trước, rồi:

```bash
dotnet run --project tools/octopath_metadata -- \
  ~/.cache/vanitas-octopath-tools/unpacked/Octopath_Traveler2/Content/Level/Sequencer/Common_Time/SeqSub_Color_City_A.uasset \
  /tmp/city-color-sequence.json
python3 tools/prepare_octopath_color_profile.py /tmp/city-color-sequence.json \
  art_source/proposals/walled-metropolis-v3/color-profile.json
```

Thêm vào layout trường
`"color_profile": "res://art_source/proposals/walled-metropolis-v3/color-profile.json"`,
rồi dựng và mở:

```bash
python3 tools/build_city_scene.py --proposal art_source/proposals/walled-metropolis-v3
./tools/run_game.sh res://art_source/proposals/walled-metropolis-v3/city.tscn
```

Công cụ trích profile từ chối ghi đè file đã tồn tại. Không commit profile,
scene và ảnh chờ duyệt. Các ảnh cục bộ gồm `street.png`, `dusk.png`,
`night.png`, `gate.png`, `overview.png`; script chụp ở `capture.gd`.

Đã kiểm tra cú pháp Python/GDScript, import Godot và render thực tế bằng
Compatibility/NVIDIA. Không chạy hoặc thêm test tự động. Chưa đo FPS trên
nhiều thiết bị; shader mới cần screen mipmaps khi dùng trong proposal.
