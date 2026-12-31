# Thư viện OCTOPATH TRAVELER I

Thư viện này nằm riêng với [OCTOPATH TRAVELER II](../octopath/README.md).
Giữ đường dẫn `res://assets/octopath1/` để các scene và SpriteFrames tìm đúng
texture. Việc nhập thư viện không thay đổi cảnh khởi động hay gameplay.

| Nội dung | Số lượng |
| --- | ---: |
| Texture PNG | 11.168 |
| Mô hình glTF có vật liệu cơ bản | 8.457 |
| Mô hình chỉ có hình học trong `recovered_models/` | 166 |
| Hoạt ảnh SpriteFrames kèm scene AnimatedSprite3D | 850 |
| Ảnh JPG trong `native-local/` | 55 |
| Âm thanh OGG | 21.580 |
| Video Theora | 1 |

Mở `animations/Enemy/Resource/EnmTX_AcbDug_S_A.tscn` để xem một mẫu.
Các mô hình trong `Map/` là từng phần của bản đồ. Vật liệu dùng texture màu
và thuộc tính cục bộ khi thiếu vật liệu cha. Shader và độ trong suốt có thể
khác bản gốc.

Xem [báo cáo hình ảnh và mô hình](conversion-report.json),
[báo cáo âm thanh](audio/conversion-report.json) và
[báo cáo video](movies/conversion-report.json).
