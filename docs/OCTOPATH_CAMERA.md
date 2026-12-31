# Camera khám phá cố định

Theo yêu cầu bỏ phóng/thu, `scripts/game_camera.gd` không còn xử lý cuộn
chuột và không xuất tham số zoom. Thành phố và đền dùng chung camera này.
Khung render giữ 16:9 bằng `window/stretch/aspect="keep"`; cửa sổ khác tỉ lệ
có viền đen, không mở rộng phần thế giới nhìn thấy.

Thông số đọc trực tiếp bằng helper UAssetAPI hiện có từ bản Octopath II cục
bộ, `Character/BP/Type/KSPlayerCharacter.uasset`:

| Nguồn | Giá trị |
| --- | --- |
| `CineCamera_GEN_VARIABLE.RelativeRotation.Pitch` | −16,015960693° |
| `CineCamera_GEN_VARIABLE.FieldOfView` | 39,995975494° ngang |
| Filmback | 36 × 20,25 mm, 16:9 |
| Focal length | 49,459999 mm |
| RelativeLocation | X −2536, Y −1, Z 915 cm |
| SpringArm.TargetArmLength | 750 cm |
| SpringArm.SocketOffset.Z | 100 cm |
| FocusSettings.ManualFocusDistance | 3500 cm |

Hierarchy SCS gắn CineCamera dưới SpringArm. Đổi centimet sang mét và xoay
hướng nhìn về trục đường VANITAS cho offset `(−0,01; 10,15; 32,86)` tính từ
rig bám nhân vật. Góc quay rig bằng pitch gốc; tọa độ local camera được đổi
bằng basis nghịch đảo để giữ offset trên sau khi nghiêng. Chuyển FOV ngang
Unreal sang FOV dọc Godot theo `2 atan(tan(horizontal / 2) / (16/9))`.

Đây là **cấu hình mặc định Blueprint khám phá**, không phải thông số cuối
cùng đã quan sát trong mọi map. Logic C++, CameraLockTrigger, map overrides,
va chạm/rotation của SpringArm và các camera cắt cảnh chưa được tái hiện.
Không dùng `TransportCameraSettings` (camera phương tiện) làm camera đi bộ.
Nhân vật và các prefab VANITAS giữ kích thước hiện tại; chưa xác nhận toàn
bộ tỉ lệ nhân vật/công trình giống game gốc.

Depth of field, color grading, ánh sáng và bloom vẫn dùng implementation
Godot hiện có, chưa tương đương từng pixel với Unreal. Không đưa chỉ số lux
của Unreal trực tiếp vào `light_energy` vì hai renderer không dùng cùng thang.

Bản thành phố để xem camera mới nằm tại
`art_source/proposals/walled-metropolis-v2/`, trạng thái **CHỜ NGƯỜI DÙNG DUYỆT**.
Không thay bố cục runtime bằng proposal chưa được duyệt. Mở bằng:

```bash
./tools/run_game.sh res://art_source/proposals/walled-metropolis-v2/city.tscn
```

Đã kiểm tra cú pháp GDScript, import editor và chụp render ngày/đêm với
khung hình cố định. Không chạy test tự động theo hướng dẫn dự án.
