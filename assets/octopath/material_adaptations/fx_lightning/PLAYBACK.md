# Phát mesh sét bằng CPUParticles3D

TỰ DUYỆT THEO CHỈ THỊ NGƯỜI DÙNG — ĐÃ TÍCH HỢP

Bổ sung `playback.tscn`: 4 emitter nguồn, 6 batch native CPUParticles3D,
29 hạt dự kiến, tổng thời lượng khoảng 0,9 giây. Chuyển delay, burst count,
rate hằng, lifetime min/max, ColorOverLife và AlphaOverLife của các bảng baked
Op=1/2 được hỗ trợ. Rate được dựng thành các lần phát tại n/rate trong
EmitterDuration, không sao chép trạng thái random seed/accumulator của Unreal.
Bảng màu/alpha dùng TimeBias và TimeScale để lấy mốc trên relative lifetime.

Kéo scene vào màn chơi; `autoplay=true` mặc định. Gọi `play()` để phát lại,
`stop()` để dừng. Signal `finished` báo lượt phát hoàn tất. Lượt bị dừng/phát
lại hủy lịch cũ, không gửi finished của lượt cũ. Có thể tắt autoplay rồi chủ
động gọi play theo sự kiện gameplay. Không tự áp sát thương hay phát âm thanh.

Đây là lớp mesh của hiệu ứng, không phải toàn bộ đòn phép. Chưa chuyển các
sprite/GPU emitter khác, vị trí nguồn, emitter-follow, source scale/rotation,
size-over-life, dynamic parameters, distortion, refraction, depth fade hay
HDR Emissiv. Trình bày mỗi mesh trong khung cao tối đa 3,2 m, không sao chép
tỷ lệ/vị trí gốc. Hạt cùng batch chồng vị trí vì location chưa được chuyển.

Shader giữ mặc định cũ cho mẫu tĩnh, chỉ bật nhân COLOR khi dùng playback.
Màu/alpha có nguồn; graph vật liệu và cách trình bày là bản dựng cho Godot.
`playback-source.json` là recipe gọn; scene lưu sẵn cấu hình native, runtime
không đọc JSON hay phụ thuộc dump UAssetAPI bên ngoài.

Đã kiểm tra cú pháp, dựng/lưu/tải lại scene và chạy render thực tế. Quan sát:
4 batch đang phát tại 0,24 s; sau khi hoàn tất không còn batch emitting,
finished nhận một lần; phát lại hoạt động, stop ẩn mọi batch và không có
finished muộn của lượt hủy. Không chạy bộ test tự động.
