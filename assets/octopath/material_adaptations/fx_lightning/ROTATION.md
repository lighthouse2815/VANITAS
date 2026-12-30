# Xoay mesh sét trong Godot

TỰ DUYỆT THEO CHỈ THỊ NGƯỜI DÙNG — ĐÃ TÍCH HỢP

`rotation_layout.tscn` bổ sung xoay vào bản source_layout, giữ API play/stop,
autoplay và finished. Các scene playback.tscn/source_layout.tscn vẫn có sẵn.

StartRotation của 4 emitter được đọc từ range constant/uniform nguồn theo
đơn vị vòng. StartRotationRate có ở MainLightning và SubLightning: nguồn chỉ
có trục Z/yaw; chuyển bằng 13 track rotation:y tuyến tính của AnimationPlayer.
Track dùng số thực nên giữ được nhiều vòng, không nội suy quaternion theo
đường ngắn nhất. Các rate có trục khác sẽ bị công cụ từ chối.

Bản dựng quy ước Euler Unreal roll/pitch/yaw thành Godot YZX, với vector
(roll, -yaw, pitch) nhân TAU, tương ứng đổi Y/Z của mesh đã xuất. Đây là
phép dựng tương ứng trong Godot, chưa đối chiếu pixel với renderer Unreal
hoặc các chế độ mesh alignment/parent rotation của Cascade.
Kích thước được áp ở hạt, xoay ở node bên ngoài để giữ thứ tự scale rồi rotate.
Pivot node vẫn là vị trí phát; box local được lấy mẫu thành điểm lúc dựng
để xoay không làm quay cả vùng phân bố. Seed vẫn lưu trong rotation-source.

Các uniform kích thước/vị trí/xoay/rate lấy mẫu lúc build, replay dùng lại;
không phục hồi chuỗi ngẫu nhiên Unreal. Đã dựng 29 hạt và 13 track xoay,
lưu/tải lại, render, phát lại/dừng. Lượt hủy không gửi finished muộn.
Không chạy bộ test tự động.

Còn thiếu phân bố cylinder, emitter-follow/Position, world-offset, dynamic
parameters, distortion và các emitter sprite/GPU khác; chưa phải toàn bộ
đòn phép. Không tự áp sát thương hay phát nhạc/âm thanh.
