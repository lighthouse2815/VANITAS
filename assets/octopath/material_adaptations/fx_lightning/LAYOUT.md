# Kích thước theo nguồn cho lớp mesh sét

TỰ DUYỆT THEO CHỈ THỊ NGƯỜI DÙNG — ĐÃ TÍCH HỢP

`source_layout.tscn` dùng chung API autoplay/play/stop/finished với playback.
Bản này giữ đơn vị mesh đã xuất glTF, thay vì đưa từng mesh về cao 3,2 m.
Đổi Y/Z đúng như TransformPosition/TransformDirection của UE Viewer;
vị trí centimet đổi sang mét, kích thước hạt là hệ số không đổi đơn vị.
Có thể đặt scene dưới một Node3D có scale đồng đều để thu nhỏ cả hiệu ứng.
Ảnh proposal dùng scale 0,08 chỉ để đưa toàn cảnh vào khung xem.

Đã chuyển:

- StartSize: vector hằng hoặc uniform riêng từng trục của 4 emitter.
- SizeMultiplyLife: bảng vector tuyến tính theo TimeBias/TimeScale và uniform
  vector hằng; dùng split_scale và Curve X/Y/Z native của CPUParticles3D.
- ParticleModuleLocation local: MainLightning tại (0, 0, -1) m và
  LightningRange trong đoạn từ (0, 0, -3) tới (0, 0, 0) m.
- Delay, burst/rate, lifetime, màu/alpha và cơ chế phát/dừng của bản trước.

Mỗi hạt có một node native để giữ kích thước vector riêng: 29 node/29 hạt.
Các uniform kích thước được lấy mẫu lúc dựng với seed 20261231, lưu sẵn
trong scene; replay không lấy mẫu lại kích thước. Lifetime và vị trí box
vẫn dùng randomness native. Không khôi phục chuỗi random seed của Unreal.
Giữ các bảng/range nguồn và seed trong layout-source.json để tái dựng.

Chưa chuyển mesh rotation/rate, emitter Position/follow, world-offset,
phân bố hình trụ của LightningRange, vị trí SubLightning/LightningCylinder,
dynamic parameters, distortion và các emitter sprite/GPU còn lại. Hai vị trí
local đã chuyển chỉ là thành phần của bố trí, chưa phải bố trí hoàn chỉnh.
Hạt vẫn có thể chồng nhau vì các module phân bố còn thiếu. Đây chưa phải
hiệu ứng đòn phép hoàn chỉnh và không áp sát thương/âm thanh.

playback.tscn tiếp tục giữ cách trình bày nhỏ gọn trước đó; source_layout là
lựa chọn riêng. Không sửa hình học hoặc UV nguồn. Đã kiểm tra cú pháp,
dựng/lưu/tải lại, import, render và vòng đời phát lại/dừng trong Godot.
Không chạy bộ test tự động.
