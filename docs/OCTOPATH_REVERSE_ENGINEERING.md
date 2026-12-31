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

## Công cụ native ngoại tuyến

`tools/inspect_octopath_native.py` dùng `pefile` và Capstone trong môi trường
riêng `~/.cache/vanitas-octopath-tools/native-inspection-env/`, không thêm
thư viện cho game. Công cụ chỉ đọc PE x86-64, ghi SHA-256 nguồn, section,
địa chỉ lời gọi trực tiếp và các cặp reflection ứng viên vào `report.json`.
Mỗi hàm có listing `.asm` riêng; nhãn do người phân tích cung cấp.

```bash
~/.cache/vanitas-octopath-tools/native-inspection-env/bin/python \
  tools/inspect_octopath_native.py /duong/dan/game.exe \
  /tmp/vanitas-native-listing-NEW \
  --function TimeZoneType_Getter=0x140f63e80 \
  --binding GetTimeZoneType
```

Địa chỉ ví dụ chỉ áp dụng cho executable đã đọc ở phiên này; đối chiếu
SHA-256 trong báo cáo trước khi dùng lại. Thư mục đầu ra phải mới và nằm
ngoài repository. Khi địa chỉ trùng đầu một entry trong PE exception table,
listing dùng đúng khoảng byte entry đó. Với leaf/candidate, công cụ dừng ở
`ret`, `jmp` hoặc `int3`, giới hạn 4096 byte và không vượt phần section có dữ
liệu trong file, cuối entry chứa địa chỉ hoặc đầu entry tiếp theo. Đây là
heuristic, không chứng minh đã tìm đủ control flow hoặc toàn bộ hàm.

`tools/ExportOctopathFunctions.java` là script Ghidra headless để xuất
pseudocode C cho danh sách hàm đã chọn. Manifest UTF-8 có hai cột phân cách
bằng tab: `LABEL` và địa chỉ VA hex; cho phép dòng trống/comment bắt đầu bằng
`#`. Nhãn phải duy nhất và chỉ chứa chữ ASCII, số, dấu gạch dưới, bắt đầu
bằng chữ. Script kiểm tra manifest trước khi tạo thư mục đầu ra, chỉ xử lý
địa chỉ trong executable memory và ghi trạng thái từng hàm vào `status.tsv`.
Nhãn được gán vào project Ghidra; dùng project phân tích riêng.

Sau khi đã import executable vào project Ghidra riêng:

```bash
/path/to/ghidra/support/analyzeHeadless /path/to/projects OctopathRender \
  -process Octopath_Traveler2-Win64-Shipping.exe -noanalysis \
  -scriptPath "$PWD/tools" \
  -postScript ExportOctopathFunctions.java /path/to/native-targets.tsv \
  /tmp/vanitas-native-decompiled-NEW
```

`-noanalysis` bỏ qua phân tích toàn bộ khi mở project; decompiler vẫn có thể
suy luận sai type hoặc thiếu function boundary. Không coi pseudocode là C++
gốc, không dùng nhãn suy đoán làm bằng chứng về ngữ nghĩa.

Kiểm tra thực tế ở bước hoàn thiện công cụ: chạy Python trên executable cục
bộ với 8 địa chỉ từ manifest hiện có, xuất đủ 8 listing; 6 listing phủ đủ
khoảng exception entry, 2 getter dùng heuristic leaf. Tìm được 3 binding
ứng viên cho hai tên `GetTimeZoneType` và `SetLevelLightParam`. Script Java
biên dịch thành công với JDK 21 và các JAR của Ghidra 11.4.2 đã có trên máy.
Script Java sau đó đã được chạy thực tế; xem kết quả bên dưới. Không thêm
hoặc chạy test tự động; không thay asset hay logic runtime của Godot.


## Kết quả chạy Ghidra thực tế (31/12/2026)

Đã import executable cục bộ vào project Ghidra riêng với `-noanalysis`,
`-max-cpu 2`, rồi chạy `ExportOctopathFunctions.java`. Ghidra 11.4.2/JDK 21
kết thúc với mã 0, lưu project thành công; `status.tsv` ghi `decompiled`
cho cả 8 hàm, đủ 8 file `.c` có nội dung. Đã đọc từng file đầu ra. SHA-256
executable khớp báo cáo assembly trước đó:

`409648e864ceec5ca0e57a493b39d808b54bef1e183c674f7f40cededacfdbcf`

Project, manifest, log và pseudocode được giữ ngoài Git tại thư mục cache
cục bộ; không đưa mã game đã dịch vào repository:

- Project: `~/.cache/vanitas-octopath-tools/render-inspection/ghidra-native-1q_ndm5r/OctopathRender.gpr`.
- Pseudocode và trạng thái: thư mục `decompiled/` cạnh project.
- Manifest: `~/.cache/vanitas-octopath-tools/render-inspection/native-targets.tsv`.
- Log: `headless.log` cạnh project.

| Nhãn do người phân tích đặt | VA | Kết quả đọc/giới hạn |
| --- | --- | --- |
| `LightStage_ClassRegistry` | `0x141082630` | Có nhánh khởi tạo registry khi con trỏ global bằng 0; decompiler cảnh báo các symbol global chồng lấn. |
| `LightStage_Constructor` | `0x140ee01d0` | Ghi vtable và default; bit float tại offset `0x248`/`0x24c` tương ứng 10000 và khoảng 0,2. |
| `TimeZoneChangeValue_Wrapper` | `0x1410f0a00` | Gọi getter ở `0x140f637d0`, ghi kết quả 4 byte; prototype lời gọi chưa đầy đủ. |
| `TimeZoneChangeValue_Getter` | `0x140f637d0` | Đọc 4 byte tại `this + 0x64`; riêng pseudocode chưa xác định được kiểu float. |
| `TimeZoneType_Wrapper` | `0x1410f0a60` | Gọi getter ở `0x140f63e80`, ghi kết quả 1 byte; prototype lời gọi chưa đầy đủ. |
| `TimeZoneType_Getter` | `0x140f63e80` | Nếu con trỏ ở `this + 0x230` bằng 0 thì trả 0; nếu có thì đọc byte ở con trỏ đó + `0x54`. |
| `ChangeTimeZoneSequencer_Wrapper` | `0x1410efa00` | Đọc tham số từ VM rồi gọi native ở `0x140f5d2c0`. |
| `ChangeTimeZoneSequencer_Native` | `0x140f5d2c0` | Có các điều kiện con trỏ/đối tượng khác nhau trước chuỗi lời gọi; chưa đặt tên ngữ nghĩa cho các callee. |

Đối chiếu trực tiếp byte executable bằng Capstone cho cả hai getter xác nhận
các offset và nhánh nêu trên. Giải mã hai bit pattern constructor theo IEEE
754 xác nhận giá trị float. Listing leaf cũ của `TimeZoneType_Getter` chỉ có
13 byte vì dừng ở `ret` đầu tiên; nhánh `jne` còn đi tới phần đọc byte và
`ret` thứ hai, tổng 18 byte ở hàm này. Vì vậy `covers_exception_range=false`
và heuristic dừng tại `ret` không bảo đảm listing đầy đủ; dùng đầu ra Ghidra
và đối chiếu control flow khi phân tích nhánh này.

Các DLL Windows không có trong project trên Linux được loader báo thiếu.
Không phân tích toàn bộ chương trình nên prototype/type của callee vẫn có
thể thiếu: chẳng hạn wrapper getter hiện được in như lời gọi không tham số,
trong khi getter dùng `rcx` làm con trỏ đối tượng theo assembly. Không dùng
pseudocode đó như mã có thể compile hoặc bằng chứng đã phục hồi API C++.
Chưa phục hồi thuật toán nội suy ngày đêm, đầy đủ LightStage hay ngữ nghĩa
các hàm con của sequencer; kết quả này chưa thay đổi hành vi game Godot.

Bộ Ghidra giải nén ban đầu thiếu quyền thực thi. Đã cấp quyền thực thi cho
`support/analyzeHeadless`, `support/launch.sh` và hai binary `decompile`,
`sleigh` dưới `Ghidra/Features/Decompiler/os/linux_x86_64/` trong cache.
Không thay cấu hình Ghidra toàn cục hoặc thêm dependency runtime cho game.
