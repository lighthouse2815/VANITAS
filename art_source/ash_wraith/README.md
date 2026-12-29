# Quỷ tro — animation đã được duyệt và tích hợp

Người dùng đã duyệt bộ hình trong `art_source/proposals/ash_wraith/` và yêu cầu
áp dụng vào game. Thư mục này giữ bản nguồn của bộ đã duyệt; proposal ban đầu
được giữ nguyên. Không áp dụng `enemy-gameplay.pending.patch`: AI hiện tại đã
được triển khai và review riêng trong `scripts/enemy.gd`.

- `ash-wraith-combat.aseprite`: nguồn có layer, 16 frame và bốn tag.
- `PROMPT.md`: prompt imagegen ban đầu, dùng thiết kế quỷ tro của VANITAS làm tham chiếu.
- `combat-atlas.json`: tọa độ, thời lượng và tag do Aseprite xuất.
- `../../assets/characters/ash_wraith_combat.png`: atlas runtime 1256 × 1256,
  gồm 4 × 4 ô 314 × 314; không trim để giữ điểm neo giữa các frame.
- `../../assets/characters/ash_wraith_frames.tres`: SpriteFrames của Godot;
  `idle` dùng frame di chuyển đầu tiên. `move` lặp trong 0,64 giây;
  `windup`, `attack`, `death` không lặp.

Xuất lại atlas và metadata từ thư mục gốc dự án bằng Aseprite đã có:

```bash
aseprite --batch --list-tags art_source/ash_wraith/ash-wraith-combat.aseprite --sheet-type rows --sheet-columns 4 --sheet assets/characters/ash_wraith_combat.png --format json-array --data art_source/ash_wraith/combat-atlas.json
godot --headless --editor --path . --import
```

Giữ thứ tự tag và kích thước ô khi sửa frame để tái sử dụng SpriteFrames.
Nếu đổi bố cục atlas, cập nhật các AtlasTexture trong resource tương ứng.
GDScript tính thời lượng từ SpriteFrames để phát đủ bốn frame lấy đà trong
`windup_duration` (mặc định 0,65 giây) và bốn frame đánh trong `attack_duration`
(0,18 giây). Điều này bù phần mili giây bị làm tròn khi xuất Aseprite.
Khi chết, quỷ ngừng va chạm và phát tín hiệu `died` ngay; node chỉ được xóa
sau khi bốn frame chết kết thúc (0,6 giây), qua `animation_finished`.
