# Nữ kiếm sĩ ronin — thiết kế đã duyệt

**Bộ runtime hiện tại:** [face-motion/](face-motion/README.md), cập nhật vùng
mặt theo [mẫu 128 px đã duyệt](face/README.md). Giữ động tác, trang phục,
kiếm và tám hướng từ bộ motion/idle dưới đây. Các phần mô tả hai hình tĩnh
bên dưới là lịch sử nguồn, không còn là implementation runtime.

Người dùng đã duyệt bản ronin v3 trong cuộc chat chính ngày 29/12/2026,
với phản hồi **“ok day”**. Hai tư thế được duyệt là kiếm trong vỏ và kiếm
đã rút. Proposal ban đầu tại `art_source/proposals/copper-swordswoman-v3-ronin/`
được giữ nguyên như bản trình duyệt; thư mục này lưu bộ nguồn chính thức.

## Bộ nguồn và asset

- `design-sheathed.aseprite`, `design-drawn.aseprite`: thiết kế đầy đủ
  1254 × 1254, mỗi file một frame; chưa tách layer cơ thể/vũ khí.
- `design-drawn.png`: PNG thiết kế đã rút kiếm.
- `master/`: master trong vỏ đã được chốt bằng `master_still.py approve`
  của skill `generate2dsprite`, dùng cho các bước làm sprite/chuyển động sau.
  `source.png` giữ nguyên PNG thiết kế trong vỏ; `master.png` là bản nền
  chroma key và `master_rgba.png` là bản cắt nền, cùng 1024 × 1024. Nhân vật
  cao 788 px, lề trên 138 px; `master.json` ghi scale, framing và nhận diện.
- `sprite-sheathed.aseprite`, `sprite-drawn.aseprite`: nguồn xuất hai PNG
  314 × 314 trong `assets/characters/ronin/`, nhân vật cùng cao 251 px.
- `../../assets/characters/ronin/states.tres`: SpriteFrames có đúng hai
  trạng thái tĩnh `sheathed` và `drawn`, mỗi trạng thái một frame, không lặp.
  Metadata `sheathed_offset` và `drawn_offset` căn chân hai hình vào gốc
  người chơi mà không chỉnh PNG đã duyệt.
- `PROMPT_*.txt`, `design-spec.json`, `provenance.json`, `qa-summary.json`:
  prompt, mô tả, nguồn, ghi nhận duyệt và kết quả kiểm tra.

Xuất lại từ thư mục gốc dự án:

```bash
aseprite --batch art_source/ronin/sprite-sheathed.aseprite --save-as assets/characters/ronin/katana_sheathed.png
aseprite --batch art_source/ronin/sprite-drawn.aseprite --save-as assets/characters/ronin/katana_drawn.png
godot --headless --editor --path . --import
```

Ảnh được tạo/chỉnh bằng imagegen tích hợp (`host-image_gen`), tham chiếu
mặt và tóc Ishmael LCD OSIR Team từ kho asset người dùng. Trang phục ronin
và katana được thiết kế theo yêu cầu; không sao chép nguyên sprite Limbus
vào thư viện runtime. Aseprite dùng lưu nguồn và xuất PNG; script của skill
dọn nhiễu alpha và chuẩn hóa kích thước bản xem đã được duyệt.

## Phạm vi hiện tại

**Cập nhật 30/12/2026:** bộ 88 clip tám hướng đã được duyệt với phản hồi
“on day”, lưu tại [motion/](motion/README.md) và dùng trong runtime.
Hai tư thế tĩnh dưới đây được giữ làm nguồn thiết kế và lịch sử triển khai.
Idle thở động được duyệt tiếp cùng ngày với phản hồi “Duyệt, ghép idle này
vào game”, lưu tại [idle/](idle/README.md) và đã thay tám idle tĩnh.

Bản ban đầu chốt **thiết kế và hai trạng thái trang bị tĩnh**, đã thay hiệp sĩ
trong `scenes/player.tscn` theo yêu cầu tiếp theo của người dùng. Khi di
chuyển/đứng yên dùng `sheathed`; trong đòn đánh dùng `drawn`, kết thúc hoặc
hủy đòn trở về `sheathed`. Hình lật trái/phải theo input hoặc hướng ngắm.
Kiếm BoxMesh cũ được ẩn, giữ cung chém và hitbox hiện có.

Hai hình 314 px có gốc chân đo tại (174,881536; 283) và (151,71123; 283).
Offset ngang tương ứng là -17,881536 và 5,28877 px, đổi dấu khi lật hình;
sprite ở độ cao 0,8064 m với pixel size 0,0064 để căn chân. PNG giữ nguyên.
Đây vẫn chưa phải bộ tám hướng hoặc animation rút/tra kiếm, di chuyển và
chiến đấu; lưới pixel cuối chưa được xác minh. Đi/chạy/nhảy hiện dùng tư thế
trong vỏ; lăn, nhảy và phản hồi trúng đòn tiếp tục dùng chuyển động Godot
đã có. Thông số vật lý, sát thương và hồi chiêu không đổi.

QA kỹ thuật của hai bản 314 px không có frame trống, chạm biên hoặc bị ép
vào ô. PNG xuất từ Aseprite khớp từng pixel RGBA với bản preview đã duyệt.
Master đã chuẩn hóa không có cảnh báo; các con số chi tiết nằm trong
`qa-summary.json` và `master/master.json`. Godot 4.7.2 đã import hai texture
thành công bằng lệnh trên. Không chạy test tự động.
