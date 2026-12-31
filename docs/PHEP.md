# Hệ thống phép thuật & cây kỹ năng

Tài liệu mô tả bộ 4 phép (Lửa, Băng, Sét, Hồi máu), hiệu ứng lên kẻ địch và cây kỹ năng 3 nhánh trong `scripts/player.gd` và `scripts/enemy.gd`.

---

## 1. Phím tắt (không trùng phím hiện có)

Mọi phím được đọc qua `InputEventKey` (`physical_keycode`, dự phòng `keycode` nếu bằng 0), bỏ qua phím lặp (`echo`) và bỏ qua tổ hợp có `Ctrl` / `Alt` / `Meta`.

| Phím | Chức năng | Ghi chú |
| --- | --- | --- |
| `1` | **Hỏa Cầu** (Phép Lửa) | Dùng được cả khi đang giữ `Shift` chạy nhanh |
| `2` | **Hàn Băng** (Phép Băng) | Dùng được cả khi đang giữ `Shift` chạy nhanh |
| `3` | **Thiên Lôi** (Phép Sét) | Dùng được cả khi đang giữ `Shift` chạy nhanh |
| `4` | **Cam Lộ** (Hồi máu) | Không tiêu tốn hồi chiêu khi sinh lực đã đầy |
| `K` | Xem cây kỹ năng & điểm còn lại | Hiển thị qua thông báo trên đầu nhân vật (`CombatNotice`) |
| `H` | Xem danh sách phép & hồi chiêu hiện tại | Hiển thị qua thông báo trên đầu nhân vật |
| `Z` | Nâng 1 bậc **Cuồng Hỏa** | Cần còn điểm kỹ năng và chưa đạt bậc 3 |
| `X` | Nâng 1 bậc **Hàn Lôi** | Cần còn điểm kỹ năng và chưa đạt bậc 3 |
| `G` | Nâng 1 bậc **Thanh Tâm** | Cần còn điểm kỹ năng và chưa đạt bậc 3 |
| `L` × 2 | Đặt lại điểm kỹ năng | Nhấn lần 2 trong vòng 3 giây để xác nhận |

> Ghi chú tương thích: trong `scripts/game_menu.gd`, các phím số `0–9` chỉ được chặn khi menu tạm dừng đang mở ở trang Bản đồ (`KEY_M`). Khi đang điều khiển nhân vật ngoài bản đồ, `1–4` không xung đột với bất kỳ thao tác nào.

---

## 2. Bốn phép thuật & hiệu ứng

Tất cả phép đều bị khóa khi nhân vật đã gục, đang lăn né, đang đỡ kiếm, đang chém hoặc đang ở trên không; có khóa nhịp tung phép ngắn (`0,18 s`) để tránh bấm nhầm chồng đòn.

| Phím | Tên phép | Hồi chiêu gốc | Tầm / Vùng | Sát thương / Hồi phục gốc | Hiệu ứng |
| --- | --- | --- | --- | --- | --- |
| `1` | **Hỏa Cầu** | `4,5 s` | Bay tối đa `9,5 m`, nổ bán kính `2,4 m` | `(sát thương kiếm × 1,15 + 10) × hệ số phép` | Đẩy lùi + **Bỏng** trong `3,5 s` (`4` sát thương mỗi `0,55 s`) |
| `2` | **Hàn Băng** | `5,5 s` | Đặt tại con trỏ tối đa `7,5 m`, vòng bán kính `3,2 m` | `(sát thương kiếm × 0,90 + 6) × hệ số phép` | Đẩy lùi + **Làm chậm** trong `3,0 s` (giảm tốc chạy còn 45%, chậm ra đòn còn 70%, hoạt ảnh 55%) |
| `3` | **Thiên Lôi** | `7,0 s` | Chọn mục tiêu quanh con trỏ (`4,0 m`) trong tầm `9,0 m`, sét lan `5,5 m` | `(sát thương kiếm × 1,35 + 12) × hệ số phép` (giảm `0,82` mỗi lần lan) | Sét lan tối đa `2` mục tiêu phụ + **Tê liệt** `0,65 s` |
| `4` | **Cam Lộ** | `10,0 s` | Bản thân | `28 + 4 × (cấp − 1)` sinh lực | Vòng ánh sáng xanh ngọc dâng lên quanh nhân vật |

- **Hệ số phép:** `1,0 + 0,2 × bậc Cuồng Hỏa` (tối đa `×1,6`).
- **Hệ số hồi chiêu:** `max(0,4, 1,0 − 0,12 × bậc Hàn Lôi)` (tối đa giảm `36%`).
- **Nhãn trạng thái trên quái (`scripts/enemy.gd`):** hiển thị ngay trên `HealthLabel` dưới dạng `[Cháy]`, `[Chậm]`, `[Tê]` kèm đổi màu sprite tương ứng.
  - Sát thương **Bỏng** và **Thiên Lôi** gọi `take_damage(..., stagger = false)` để tránh làm gián đoạn phản hồi không mong muốn; riêng **Thiên Lôi** gọi `apply_shock(0.65)` để gây tê liệt/ngắt đòn chuẩn bị của quái thường (vẫn tôn trọng miễn ngắt đòn khi Boss đang `WINDUP` / `ATTACK`).
  - Quái chết do cháy vẫn phát tín hiệu `died` bình thường (tính kinh nghiệm và tiến độ nhiệm vụ).

---

## 3. Cây kỹ năng 3 nhánh

- Số điểm kỹ năng tối đa: `max(0, rank_level() - 1)`.
- Với `LEVEL_XP := [0, 30, 80, 150, 240, 350]` (tối đa cấp 6), người chơi có tối đa **5 điểm** để phân bổ.
- Mỗi nhánh có thể nâng tối đa **3 bậc** (`MAX_TALENT_RANK := 3`).

| Nhánh | Phím nâng | Tên | Bậc 1 | Bậc 2 | Bậc 3 |
| --- | --- | --- | --- | --- | --- |
| `talents[0]` | `Z` | **Cuồng Hỏa** | +20% sát thương phép, +2 bỏng/nhịp, +2 sát thương kiếm | +40% sát thương phép, +4 bỏng/nhịp, +4 sát thương kiếm | +60% sát thương phép, +6 bỏng/nhịp, +6 sát thương kiếm |
| `talents[1]` | `X` | **Hàn Lôi** | −12% hồi chiêu phép, +0,8s làm chậm, +1 mục tiêu lan | −24% hồi chiêu phép, +1,6s làm chậm, +2 mục tiêu lan | −36% hồi chiêu phép, +2,4s làm chậm, +3 mục tiêu lan |
| `talents[2]` | `G` | **Thanh Tâm** | +10 sinh lực tối đa, +12 hồi máu, +1 giảm sát thương | +20 sinh lực tối đa, +24 hồi máu, +2 giảm sát thương | +30 sinh lực tối đa, +36 hồi máu, +3 giảm sát thương |

- Khi nâng **Cuồng Hỏa**, `attack_damage` tăng ngay `+2`.
- Khi nâng **Thanh Tâm**, `max_health` và `health` (nếu còn sống) tăng ngay `+10`, đồng thời getter `defense` tự cộng thêm bậc Thanh Tâm (tự động phản ánh lên trang Nhân vật `C` trong `game_menu.gd`).
- Khi đặt lại bằng `L × 2`, `attack_damage`, `max_health`, `health` và `talents` được hoàn nguyên đồng bộ.

---

F5 lưu điểm đã phân bổ. Khi tải ô cũ, bạn có thể phân bổ lại điểm theo cấp hiện tại.
