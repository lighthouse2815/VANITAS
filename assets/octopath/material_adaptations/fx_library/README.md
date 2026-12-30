# Các biến thể vật liệu mesh FX có liên kết nguồn

Đã tự duyệt và tích hợp 48 scene biến thể, 36 ShaderMaterial trên 15 mesh
nguồn khác nhau. Bao gồm vòng phép, cung/vệt chém, vệt đâm, mũi tên và sét.
Ba mesh sét đã có bản trước; bộ này thêm biến thể trên 12 mesh khác.
Không tính các biến thể là model nguồn mới.

Quét 1.103 particle, 3.507 liên kết reachable/LOD đang bật, không lỗi đọc.
manifest lưu mesh gốc và các particle/LOD/material dẫn đến từng biến thể.
Dùng scene trong models hoặc gallery/closeup để xem. Scene có texture cuộn,
mask opacity và xoay texture theo tham số nguồn. Màu trung tính của texture;
chưa có particle color, HDR intensity hoặc dynamic parameters của từng đòn.
Công thức shader là bản tương ứng Godot như bộ fx_lightning, không graph gốc.

Các biến thể không có lifetime/spawn/motion/gameplay riêng: khi ghép màn chơi
phải điều khiển bật/tắt. Bộ playback sét riêng vẫn có API play/stop/finished.
Không chuyển depth fade, refraction, distortion hoặc emitter behavior trong
bộ vật liệu này. 82 cặp mesh-material khác còn pending do master/blend/switch;
không thay bằng material phỏng đoán. Unlinked trong audit tính trên 83 mesh
recovery thiếu material, gồm cả environment đã có bản Godot ở bộ khác.

Các glTF/BIN và báo cáo recovery gốc giữ nguyên. Chỉ tạo wrapper override
cho dummy_material_0, không ghi đè slot có material sẵn. import-check.json là
kết quả tải/instantiate bộ này; không thay báo cáo recovery hoặc toàn thư viện.

Bổ sung xử lý các họ BaseTexture/Opacity đơn giản và blend cộng sáng. Khi
OpacityTexture_Switch=false, shader bỏ mask riêng; không bật mask chỉ vì
texture đó có tham chiếu kế thừa. Chỉ nhận switch tường minh, không đoán
mặc định nguồn. Blend Additive dùng cùng shader chuyển blend_mix thành
blend_add, không nhân bản logic shader thủ công.

Đây là thư viện để chọn dùng, chưa ghép thêm vào các scene chơi hiện tại.
