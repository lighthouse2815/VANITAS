# Vật liệu Godot bổ sung cho Octopath

Người dùng đã cho phép tự hoàn thiện, không cần chờ duyệt từng proposal.
Bộ tài nguyên này đã được chuyển vào runtime từ bản xem trước cục bộ.

| Thư mục | Model | Material | Nội dung |
| --- | ---: | ---: | --- |
| `environment/` | 45 | 11 | Nước, thác, kính, gương, nền hai lớp, đá và lá có mask |
| `fx_lightning/` | 3 | 2 | Mẫu mesh sét, có liên kết material từ particle nguồn |
| `normals/` | 3.252 | 635 | Bổ sung normal map trên UV0, 387 ImageTexture riêng |

Kéo scene `.tscn` trong `models/` vào màn chơi. Scene giữ hình học/UV gốc và
chỉ thay material ở các surface được ghi trong `manifest.json`. Các scene
`gallery.tscn`, `closeup.tscn` để xem mẫu; `normals/comparison.tscn` so sánh
màu cơ bản với normal map dưới cùng ánh sáng. Tất cả tham chiếu runtime đều
nằm trong project, không cần thư mục proposal hoặc cache công cụ bên ngoài.

Nước/thác dùng shader VANITAS; kính/gương dùng PBR. Không có khúc xạ hay
phản chiếu gương theo mặt phẳng. Nền dùng phép trộn mới, đá dùng material
VANITAS; lá chưa có gió/debris. Normal giữ màu, alpha và thiết lập material
đang được Godot sử dụng; 337 model vẫn có surface chưa nâng cấp, được ghi rõ.

Không suy đoán các kênh `MaskMap` thành ORM/phát sáng. 38 mesh FX/phụ trợ,
113 clip thiếu atlas và các giới hạn map/gameplay/particle của thư viện gốc
vẫn còn. Không tính các bản dựng Godot này là đã khôi phục shader Unreal gốc.
Chưa tự có collision hoặc hành vi gameplay khi kéo vào scene.

`import-check.json` ghi lượt tải/instantiate hai bộ environment và normals;
`fx_lightning/import-check.json` ghi lượt kiểm tra bổ sung mẫu FX.
Không thay báo cáo kiểm tra toàn thư viện hoặc báo cáo recovery nguồn.

Ba mesh trong `fx_lightning/` là lớp hiển thị bổ sung cho nhóm FX còn thiếu;
đã có playback một phần cho lịch phát, lifetime, màu/alpha qua
`fx_lightning/playback.tscn`. Chưa chuyển toàn bộ particle behavior. Xem README và manifest trong
thư mục đó để biết nguồn liên kết, tham số và các phần chưa chuyển.

## Bộ FX mở rộng và phần còn lại

`fx_library/`: 48 scene biến thể, 36 material trên 15 mesh nguồn (12 mesh
thêm ngoài ba mesh sét). Xem manifest để chọn đúng biến thể theo particle.
`remaining-work.json` liệt kê cụ thể 23 mesh chưa có bản thích ứng và 82 cặp
FX/material chưa hỗ trợ, cùng các nhóm dữ liệu Unreal chưa port.
Đây là thư viện tài nguyên chuyển đổi, chưa phải toàn bộ game được port.
