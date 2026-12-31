# Đọc implementation Octopath II cục bộ

Đã dùng UAssetAPI hiện có để đọc cả `ScriptBytecode` của FunctionExport,
không chỉ các giá trị mặc định. Nguồn là `.uasset/.uexp` đã giải nén tại
`~/.cache/vanitas-octopath-tools/unpacked/Octopath_Traveler2/Content/`.
Không tìm thấy mã nguồn C++ của game trong bản đóng gói. Không gọi bytecode
Blueprint hoặc metadata là toàn bộ mã nguồn của game.

## Camera: luồng xử lý đã đọc

`Camera/BP/OperationPlayerCameraComponent` chứa 23 FunctionExport.

- `InitPlayerCamera` gọi `RegisterCamera`, đặt filmback `16:9 DSLR`, lưu
  cấu hình mặc định và khởi tạo khoảng lấy nét cho camera lock.
- `RegisterCamera` lấy vị trí thế giới của camera và nhân vật, trừ hai vị
  trí để ghi `CameraInitOffset`, rồi kích hoạt camera.
- `SetDefaultCameraParameter` lưu rotation, scale nhân vật, filmback,
  lens settings, focus settings, focal length và aperture đang hoạt động.
- `SetCameraParameter` có nhánh đổi transform; có thể đổi scale nhân vật,
  rotation, offset camera, filmback, focus, focal length và aperture.
- `UpdateCameraLock` tính vị trí từ vị trí nhân vật, `CameraInitOffset`
  nhân `CameraDistanceRate`, cộng `m_PosInterpOffset`; sau đó xét từng trục
  khóa và nội suy chuyển trạng thái. Sentinel trục chưa khóa là −10000.
- `ResetCameraPosition` ghi lại vị trí thế giới từ offset và trạng thái
  khóa. Đây không phải cơ chế cuộn chuột chỉnh FOV.

`Level/Level/City/Twn_Cty_1_1_A_Art` có các trigger `m_bLock`, `m_bUnlock`,
`m_bLockX/Y/Z` và các holder spline giới hạn theo vùng. Bản VANITAS chỉ
đổi pitch/FOV và bám nhân vật chưa tái hiện luồng này. Các con số trong
[OCTOPATH_CAMERA.md](OCTOPATH_CAMERA.md) là cấu hình Blueprint ban đầu,
không chứng minh khung hình cuối cùng của mọi vùng giống game gốc.

## Ánh sáng và hậu kỳ: nguồn thật đã lần theo

`Environment/Resource/Sky/BP/BP_LightStudio` kế thừa native class
`/Script/Majesty.LightStage`. Asset đã đọc có cấu trúc component và tham
chiếu MPC/material, nhưng không có FunctionExport cho thuật toán native đó.
Muốn khẳng định cách xử lý bên trong cần thêm dữ liệu; hiện chưa có C++.

Sequence `Level/Sequencer/City/Seq_TimeZoneChange_Twn_Cty_C` ghép bốn phần:

- `Common_Time/SeqSub_Town_Default`;
- `Common_Time/SeqSub_Color_City_A`;
- `Common_LightFX/SeqSub_LightFX_Village`;
- `Common_Character/SeqSub_Character_Default`.

Đã đọc các channel/keyframe trong hai sequence Common_Time, gồm thời điểm,
giá trị, tangents và interpolation mode. Ví dụ `SeqSub_Color_City_A`:

| Track | Dữ liệu quan sát |
| --- | --- |
| `Settings.BloomIntensity` | keyframe có giá trị 8 và 20 |
| `Settings.WhiteTemp` | các đoạn 8000, 10000 và 5000 K |
| `Settings.AmbientOcclusionIntensity` | keyframe giá trị 1 |
| `Settings.AmbientOcclusionRadius` | keyframe giá trị 20 |
| `Settings.ColorSaturation` | bốn channel, thay đổi theo sequence |
| `Settings.ColorGammaShadows` | bốn channel, thay đổi theo sequence |

Không quy đổi thời điểm keyframe thành giờ trong ngày khi chưa xác nhận
timeline/timezone mapping. Không chép số bloom hoặc AO sang Godot rồi coi
là tương đương: hai renderer có pipeline, thang đo và công thức khác nhau.
Cũng cần xét section range, thứ tự pha trộn và track override giữa các
subsequence trước khi chọn giá trị cuối cùng.

Bản trích track cục bộ, không đưa vào Git:
`~/.cache/vanitas-octopath-tools/render-inspection/postprocess-tracks.json`.
Các JSON bytecode/sequence đầy đủ phục vụ đọc nằm trong `/tmp/vanitas-*`.
Đây là dữ liệu phân tích, chưa phải implementation Godot đã chuyển xong.

## Vì sao bản hiện tại chưa giống

Camera chỉ là một phần. Importer đã chuyển mesh/texture và một phần normal,
nhưng chưa chuyển toàn bộ material graph, ánh sáng native, shadowing,
color grading và depth of field. Shader hậu kỳ hiện tại là bản dựng riêng
cho Godot; bố cục thành phố mới cũng khác map New Delsta gốc.

Kết quả đọc này là căn cứ cho việc chuyển từng phần và so sánh render;
không phải bằng chứng rằng bản đồ đang mở đã giống Octopath. Giữ yêu cầu
camera cố định, không zoom, và quy trình duyệt proposal trước khi tích hợp.

Kiểm tra đã làm: đọc thành công các asset bằng helper UAssetAPI hiện có,
đối chiếu tên FunctionExport/call và liên kết track-section, giữ keyframe
nguyên gốc trong báo cáo. Không chạy hoặc thêm test tự động.
