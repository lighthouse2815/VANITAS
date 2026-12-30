# Thư viện OCTOPATH TRAVELER II chuyển đổi

Nguồn là file `.pak` v1.1.0 cục bộ do người dùng cung cấp. Giữ cấu trúc
thư mục để tránh ghi đè các asset trùng tên. Thư viện này không thay nhân vật,
map hoặc logic chơi hiện tại của VANITAS.

| Nhóm | Số tài nguyên đã chuyển |
| --- | ---: |
| Texture PNG/HDR | 39.296 |
| Mô hình glTF có vật liệu màu cơ bản | 4.013 |
| Mesh được giữ lại, còn thiếu một phần/toàn bộ vật liệu | 83 |
| Clip SpriteFrames kèm scene 3D | 18.626 |
| Ảnh/font dùng trực tiếp | 363 |
| Luồng âm thanh OGG | 38.342 |
| Video nền Theora | 4 |

Trong 110 mô hình từng bị chặn, đã khôi phục thêm 27 mô hình có đủ tham chiếu
texture màu cơ bản; 38 mô hình giữ được một phần vật liệu và 45 mô hình chỉ
có hình học. Cả 110 file đều import và instantiate được trong Godot. Xem
[`recovered_models/`](recovered_models/README.md) và mở
`scenes/octopath_recovered_models_gallery.tscn` để xem đúng tình trạng từng mẫu.
83 mô hình thiếu vật liệu vẫn nằm trong danh sách giới hạn; không tính chúng
là mô hình đã khôi phục đầy đủ.

Bộ vật liệu Godot bổ sung đã tích hợp tại [`material_adaptations/`](material_adaptations/README.md):
45 model môi trường có vật liệu thay thế và 3.252 model được bổ sung normal map.
Dùng các scene bao ngoài trong thư mục này khi cần phiên bản nâng cấp. Đây là
bản dựng tương ứng cho Godot; các số liệu khôi phục nguồn ở bảng trên giữ nguyên.

113 clip mẫu thiếu dữ liệu được liệt kê với lý do trong báo cáo. Các clip này
trỏ vào texture 4×4 gốc không đủ vùng cắt, không có hình đầy đủ để khôi phục.

- Texture PNG/HDR: kéo vào Godot để dùng với sprite, material hoặc môi trường.
- `native/`: ảnh và font TTF đã có định dạng Godot đọc trực tiếp trong archive.
- `native-local/`: ảnh/font có sẵn bên ngoài archive trong bản game cục bộ.
- `audio/`: Ogg Vorbis chất lượng 4, chuyển từng luồng HCA không mã hóa từ AWB;
  giữ sample rate và số kênh, phát dữ liệu gốc một lần, không thêm lượt lặp.
  Tên file ghi ngân hàng, số thứ tự và wave ID; không giả định tên cue/gameplay.
  Đây là chuyển mã có mất dữ liệu, không phải bản sao PCM nguyên mẫu.
  Gồm ngân hàng AWB rời và ngân hàng nhớ nhúng trong cue sheet; xem cả
  `conversion-report.json` và `memory-conversion-report.json` trong `audio/`.
- `movies/`: video nền USM chuyển sang Theora 3,5 Mbps (1080p) / 2 Mbps (720p), dùng với
  `VideoStreamPlayer`. Giữ tốc độ khung hình gốc; không dựng thêm frame.
- Mô hình glTF + BIN: kéo file `.gltf` vào scene; texture đã được nối đường dẫn.
- `animations/`: mỗi clip có `SpriteFrames` `.tres` và scene `AnimatedSprite3D`
  `.tscn`. Gọi `play("default")` để phát; bật billboard và bộ lọc nearest.
  Giữ FPS, số nhịp mỗi frame, atlas và điểm neo từ metadata gốc. Clip mặc
  định lặp để dùng như tài nguyên; trạng thái lặp/event của actor Unreal không
  được chuyển. Giữ đơn vị gốc quy đổi centimet sang mét, chưa chỉnh kích thước
  cho nhân vật VANITAS. Có thể dùng cùng `.tres` với `AnimatedSprite2D`.

`conversion-report.json` là danh sách đầu ra và lỗi chuyển đổi cụ thể;
`import-check.json` ghi kết quả tải resource và instantiate scene trong Godot.
`model-recovery-import-check.json` là lượt kiểm tra bổ sung 110 model được cứu;
lượt kiểm tra toàn thư viện trước đó trong `import-check.json` được giữ nguyên.
Import thành công không đồng nghĩa shader giống hệt game gốc hoặc mọi góc nhìn
đã được duyệt bằng mắt. Mô hình chưa tự có collision/gameplay; khi ghép map cần
thêm va chạm theo cách dùng, như scene khu chợ đã có.

## Giới hạn đã xác nhận

Không chuyển map Unreal thành map Godot, blueprint/C++, widget logic, navmesh,
particle behavior, material graph hoặc clip hoạt ảnh xương. Cue sheet, điểm
kích hoạt âm thanh và logic lặp của CRIWARE không được chuyển sang gameplay.
Âm thanh/video có báo cáo riêng trong thư mục tương ứng.
`source-inventory.json` ghi kiểm kê nguồn và
trạng thái từng nhóm. Không coi các phần này là đã chuyển xong.

Mô hình có material thiếu diffuse, tham chiếu không xác định hoặc blend mode
đặc biệt nằm trong danh sách lỗi, không thay bằng màu giả. Material còn lại
dùng diffuse và thuộc tính alpha/two-sided kế thừa từ material gốc; roughness
đặt 0.85, metallic 0. Chưa chuyển normal map, emissive hoặc texture packing của
shader Unreal. PNG của các phần không hỗ trợ vẫn có thể dùng riêng.
Texture trong `Level/` gồm dữ liệu ảnh của các level gốc; việc đọc được ảnh
không tự khôi phục lightmap hoặc bố trí level cho Godot.

Asset gốc thuộc chủ sở hữu tương ứng; chuyển đổi không cấp quyền phát hành
lại và không làm chúng trở thành asset theo giấy phép của VANITAS.

## Tái tạo và kiểm tra import

Các công cụ là công cụ ngoại tuyến, không phải dependency runtime của Godot:
[repak v0.2.3](https://github.com/trumank/repak/releases/tag/v0.2.3),
[UE Viewer](https://github.com/gildor2/UEViewer),
[UAssetAPI 1.1.0](https://github.com/atenfyr/UAssetAPI),
[WannaCRI 0.3.3](https://pypi.org/project/WannaCRI/),
[vgmstream r2168](https://github.com/vgmstream/vgmstream/releases/tag/r2168)
và FFmpeg.

1. Giải nén archive không mã hóa ra ngoài repository bằng repak.
2. UE Viewer: `-export -game=ue4.27 -gltf -png -sounds -3rdparty`, mỗi nhóm
   `Octopath_Traveler2/Content/NHOM/*`; dùng thư mục giải nén làm `-path`,
   thư mục ngoài repo làm `-out`. Giữ cả `.mat` và `.props.txt`.
3. Xuất metadata sprite và flipbook từ thư mục `Content` bằng helper:

   ```bash
   dotnet run --project tools/octopath_metadata -- CONTENT METADATA.jsonl ERRORS.txt --bulk
   python3 tools/import_octopath_library.py EXPORT_DIRECTORY METADATA.jsonl UNPACKED_DIRECTORY LOCAL_GAME_DIRECTORY
   python3 tools/import_octopath_audio.py CRIWARE_DIRECTORY VGMSTREAM_CLI
   dotnet run --project tools/octopath_metadata -- CONTENT/Sound MEMORY_BANK_DIRECTORY --memory-banks
   python3 tools/import_octopath_audio.py MEMORY_BANK_DIRECTORY VGMSTREAM_CLI memory-conversion-report.json 1
   python3 tools/demux_octopath_movies.py MOVIE_DIRECTORY DEMUXED_DIRECTORY
   python3 tools/import_octopath_movies.py DEMUXED_DIRECTORY
   godot --headless --editor --path . --import
   godot --headless --path . --script tools/check_octopath_import.gd
   ```

4. Khi có báo cáo lỗi model từ lần nhập đầu, đọc lại tham số vật liệu kế thừa
   và giữ hình học cho các slot chưa xác định:

   ```bash
   python3 tools/import_octopath_library.py EXPORT_DIRECTORY /dev/null --recover-models
   godot --headless --editor --path . --import
   godot --headless --path . --script tools/check_octopath_import.gd -- --directory=res://assets/octopath/recovered_models
   ```

   Metadata không được dùng trong chế độ này. `source-material-references.json`
   lưu tham chiếu material đã đọc từ source bằng UAssetAPI, giúp tránh nhầm
   tên trùng khi chạy lại.

Không đưa thư mục giải nén, JSONL thô, log hoặc công cụ tải về vào Git.
WannaCRI cài trong môi trường công cụ riêng theo `tools/octopath_movies_requirements.txt`.
Helper chỉ đọc dữ liệu, không tìm khóa hoặc vượt mã hóa. Mọi lỗi được ghi rõ;
không dựng lại phần asset thiếu.
