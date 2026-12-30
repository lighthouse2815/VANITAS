# Mesh FX sét có tham chiếu nguồn

TỰ DUYỆT THEO CHỈ THỊ NGƯỜI DÙNG — ĐÃ TÍCH HỢP

Ba mesh `FxMD_Btl_lightning_A`, `FxMD_Btl_lightning_B`, `FxMD_Btl_bow_A`
đã có mẫu ShaderMaterial Godot. Hai material nguồn là `FxMii_LIghtningMdl_A`
và `FxMii_LightningShock_A`; manifest lưu bốn liên kết emitter/LOD đang bật
của `FxPS_Btl_Tar_Thunder_All_A`, với `bOverrideMaterial=true`. LOD bị tắt
không được chọn. Không gán material dựa vào việc chúng chỉ cùng xuất hiện
trong danh sách imports.

Shader Godot mới lấy texture BaseTexture/OpacityTexture, tiling, scroll,
rotation và OpacityPower kế thừa từ nguồn. Đây là bản dựng tương ứng:
opacity dùng pow(mask.r, power) nhân độ sáng texture, xoay theo vòng và cuộn
bằng TIME. Không khẳng định đây là graph Unreal gốc. Mẫu dùng màu texture
trung tính, unshaded, alpha blend và không đổ bóng.

Chưa chuyển particle color/HDR intensity, dynamic parameters, spawn, lifetime,
chuyển động, depth fade, refraction, distortion hoặc trigger/sát thương.
Không phải toàn bộ đòn sét. Có thể kéo scene mesh vào cảnh để dùng làm lớp
hiển thị FX; cần điều khiển bật/tắt và màu/chuyển động theo gameplay riêng.

Đã dựng/lưu/tải lại ba scene và hai material; render OpenGL cho thấy texture
cuộn theo thời gian. Mesh mảnh và trong suốt nên hiển thị nhẹ trên nền sáng.
Không đổi glTF/BIN hay báo cáo recovery nguồn. `closeup.tscn` xem ba mẫu.

Đã bổ sung [playback.tscn](playback.tscn) và [hướng dẫn phát lại/dừng](PLAYBACK.md).
Phần này chuyển lịch phát, lifetime, màu/alpha cho lớp mesh; các giới hạn
particle khác ở trên vẫn còn.

Đã bổ sung [source_layout.tscn](source_layout.tscn) dùng kích thước theo nguồn,
đường cong từng trục và hai thành phần vị trí local; xem [LAYOUT.md](LAYOUT.md).
Bản playback nhỏ gọn trước đó tiếp tục có sẵn.

[rotation_layout.tscn](rotation_layout.tscn) bổ sung góc xoay ban đầu và xoay
liên tục vào bản source_layout. Xem [ROTATION.md](ROTATION.md) để đọc quy đổi,
seed và giới hạn chưa đối chiếu với renderer Unreal.

[cylinder_layout.tscn](cylinder_layout.tscn) bổ sung phân bố đĩa Godot cho
LightningRange theo bán kính nguồn; xem [CYLINDER.md](CYLINDER.md) về default chưa xác nhận.
