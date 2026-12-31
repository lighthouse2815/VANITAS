# Dịch ngược phần camera và thời điểm của bản game cục bộ

Phạm vi là camera/hiển thị/ngày đêm của Octopath II đã có trên máy. Chỉ đọc
asset và executable, không sửa file game. Không coi kết quả dịch ngược là
mã nguồn C++ gốc hoặc implementation Godot đã chuyển xong.

## Blueprint: listing có địa chỉ lệnh

Helper UAssetAPI hiện có được thêm chế độ `--kismet`: giải mã FunctionExport,
tính offset mỗi expression bằng API `GetSize(asset)` của thư viện, rồi đối
chiếu tổng với `ScriptBytecodeSize`. Sai kích thước thì dừng, không xuất
offset ước lượng.

`tools/disassemble_octopath_blueprint.py` chuyển JSON đó sang listing VM
dễ đọc: biến, lời gọi, phép gán, nhảy có điều kiện, flow stack, switch,
struct, array và return. Giữ địa chỉ bytecode cho từng lệnh. Opcode chưa
dịch được vẫn được ghi rõ và thống kê, không thay bằng logic giả.

Các asset đã đọc thực tế:

| Asset | Hàm Blueprint | Expression chưa dịch ở lượt cuối |
| --- | ---: | ---: |
| `Camera/BP/OperationPlayerCameraComponent` | 23 | 0 |
| `Character/BP/Type/KSPlayerCharacter` | 71 | 0 |
| `TimeZone/BP/TimeZoneManagerBP` | 2 | 0 |

Tổng 96 hàm. Con số 0 chỉ nói các opcode đã gặp có biểu diễn trong listing;
không chứng minh đã phục hồi type, cấu trúc Blueprint editor hoặc ngữ nghĩa
thân các hàm native được gọi. Listing không phải source có thể compile.

Ví dụ tái tạo camera listing bằng công cụ đã có:

```bash
dotnet run --project tools/octopath_metadata -- \
  ~/.cache/vanitas-octopath-tools/unpacked/Octopath_Traveler2/Content/Camera/BP/OperationPlayerCameraComponent.uasset \
  /tmp/camera-bytecode.json --kismet
python3 tools/disassemble_octopath_blueprint.py /tmp/camera-bytecode.json \
  ~/.cache/vanitas-octopath-tools/render-inspection/camera-listing-NEW
```

Đầu ra gồm `blueprint.kismet.txt` và `report.json`. Output directory phải mới.
Listing đã tạo trên máy nằm dưới
`~/.cache/vanitas-octopath-tools/render-inspection/`: `camera-listing-v1`,
`player-listing-v2`, `timezone-listing-v1`. Không commit dữ liệu game đã dịch.

## Native: phân biệt metadata và code thực thi

Executable là PE x86-64, không có symbol table COFF. Debug directory còn tên
PDB, nhưng không tìm thấy PDB đi kèm trong bộ game trên máy. Điều này vẫn
cho phép đọc machine code, nhưng thiếu tên biến, type và nhiều tên hàm.

Tên reflection còn trong `.rdata`. Cặp tên/địa chỉ tìm được có thể trỏ tới
hàm dựng metadata UFunction, không nhất thiết là hàm xử lý gameplay. Ví dụ
địa chỉ ứng viên của `SetLevelLightParam` đã quan sát là hàm lấy/dựng metadata;
không được gắn nhãn đó thành thuật toán cập nhật ánh sáng.

Đã lần được class registration, constructor và vtable của `ALightStage`;
quan sát constructor ghi các default, trong đó có float 10000 và 0,2 khớp
shadow distance/bias trong metadata. Việc này chưa phục hồi toàn bộ LightStage.

Đã lần các wrapper `GetTimeZoneChangeValue`, `GetTimeZoneType` và
`ChangeTimeZoneSequencer` tới code được gọi bên trong. Nhãn hàm là nhãn do
người phân tích đặt sau khi đối chiếu call site, không phải symbol phục hồi.

Kiểm tra đã làm: build/chạy helper .NET trên ba asset thực, đối chiếu kích
thước bytecode; chạy công cụ listing và đọc kết quả/các thống kê opcode.
Không chạy hoặc thêm test tự động theo hướng dẫn dự án.
