# Phân bố cylinder cho LightningRange

Đã tự duyệt theo chỉ thị người dùng và tích hợp cylinder_layout.tscn.
Kế thừa rotation_layout, thêm bán kính 300 cm (3 m), chiều cao 0 và tâm
(0,0,0) từ ParticleModuleLocationPrimitiveCylinder của LightningRange.
Bản Godot lấy mẫu đều trên đĩa XY nguồn (XZ Godot), bán kính sqrt(random)*R.
Vị trí lấy mẫu lúc dựng, cùng seed 20261231, replay dùng lại.

Đây là lựa chọn phân bố của Godot. Source không ghi tường minh các default
surface-only, height-axis, positive/negative axes hoặc velocity của module;
chưa xác nhận các default đó nên không tính module nguồn là chuyển hoàn toàn.
Không thêm vận tốc cylinder. Recipe vẫn giữ module trong unconverted_modules.
Bản rotation_layout trước đó giữ nguyên. Emitter-follow/Position, world-offset,
dynamic parameters và các sprite/GPU emitter vẫn chưa chuyển.
