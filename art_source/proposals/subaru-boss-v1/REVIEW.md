# Subaru — boss cận chiến

**ĐÃ DUYỆT CHO ĐỀN TRO**

[Xem chuyển động](preview.gif) · [Xem toàn bộ khung](preview.png)

Mẫu V7 đã duyệt, nhịp thở từ Sprite Forge pixel_motion breath. ImageGen (host_image) vẽ 18 tư thế chạy, ra đòn và gục ngã. Aseprite ghép 20 hình thành 24 khung, dùng lại tư thế thủ và trúng đòn. Trục chân (56, 82) trên ô 112 × 88 px. Đứng nhìn trước, chiến đấu hướng phải, dùng flip_h khi quay trái theo enemy.gd.

| Tag | Khung từ 0 | Thời lượng | Cách phát |
|---|---|---|---|
| idle | 0–1 | 1140 ms | lặp |
| move | 2–7 | 500 ms | lặp |
| windup | 8–10 | 650 ms | một lần |
| attack | 11–12 | 180 ms | một lần |
| recover | 13–15 | 850 ms | một lần |
| hurt | 16–17 | 250 ms | một lần |
| death | 18–23 | 1330 ms | giữ hình cuối |

Nguồn chỉnh sửa là subaru.aseprite. Tệp `atlas.png` gồm 6 cột × 4 hàng. Dùng thời lượng trong atlas.json vì GIF làm tròn đến 10 ms.
