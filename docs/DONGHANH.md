# Hệ thống đồng hành (Đồng đội chiến đấu · Thú cưng · Cưỡi ngựa)

Script tự lấy `get_parent()` làm nút `Player` (`CharacterBody3D`), hoãn việc gắn các actor 3D vào `player.get_parent()` bằng `call_deferred("_attach_world_nodes")` để tránh lỗi cây node đang khởi tạo, và tự dọn dẹp khi rời cảnh (`_exit_tree`). Trạng thái đội hình, thú cưng và trạng thái cưỡi ngựa được lưu bằng `static var` để giữ nguyên khi chuyển giữa các map trong cùng phiên chơi (cùng quy ước với `scripts/player.gd`).

## Phím tắt (chỉ dùng `B` và `V`)

Chỉ đăng ký hai phím chữ `B` và `V` để không xung đột với các phím phép thuật do người khác phát triển:

| Phím | Chức năng | Vòng chuyển đổi / Hành vi |
| :--- | :--- | :--- |
| **`B`** | Đồng đội chiến đấu | `Lính hộ vệ` → `Sói đồng hành` → `Lính + Sói` → `Ẩn đồng đội` |
| **`Shift + B`** | Thú cưng đi theo | `Mèo mướp` → `Chó vàng` → `Thỏ nâu` → `Ẩn thú cưng` |
| **`V`** | Lên / xuống ngựa | Bật/tắt cưỡi ngựa nâu có yên (tăng tốc đi `7,8 m/s`, chạy `11,5 m/s`) |

Bảng trạng thái nhỏ hiển thị ở góc dưới bên phải màn hình để không đè lên thanh máu, la bàn, `RollStatus` hoặc khung hội thoại.

## Tài nguyên có sẵn đã sử dụng

### 1. Đồng đội chiến đấu

- **Lính hộ vệ (`2840_KenKuSoldier_Mle`)**
  - Đứng / đi / chạy đủ 3 hướng `FR`, `BK`, `LS`: `assets/octopath/animations/Character/Resource/NPC/2840_KenKuSoldier_Mle/ChrEvcTX_KenKuSoldier_Mle_{Nidl,Nwlk,Nrun}_{FR,BK,LS}.tres`.
  - Tấn công kiếm: `ChrEvcTX_KenKuSoldier_Mle_Batk_SWD_LS_adds.tres` (đã loại bỏ 2 frame đầu hoàn toàn trống, căn lại `offset = (±33, 62)` để chân không lệch khi chém) kèm hiệu ứng cung chém tái sử dụng `assets/shaders/slash.gdshader`.
  - Chỉ số: sát thương `12`, tầm đánh `1,95 m`, hồi đòn `1,1 s`, phát hiện địch trong `9,5 m` quanh người chơi.

- **Sói đồng hành (`5005_KarPartnerWolf_Oth`)**
  - Đứng / đi / chạy đủ 3 hướng `FR`, `BK`, `LS`: `assets/octopath/animations/Character/Resource/EVC/5005_KarPartnerWolf_Oth/ChrEvcTX_KarPartnerWolf_Oth_{Nidl,Nwlk,Nrun}_{FR,BK,LS}.tres`.
  - Không có clip `Batk` riêng nên đòn đánh thể hiện bằng động tác lao nhanh về phía mục tiêu kèm tia lửa và ánh sáng lóe nhẹ.
  - Chỉ số: sát thương `9`, tầm đánh `1,75 m`, hồi đòn `0,85 s`, phát hiện địch trong `10,0 m` quanh người chơi, tốc độ cao hơn lính.

### 2. Thú cưng (không tham chiến)

- **Mèo mướp (`6008_Cat_A`)**: `assets/octopath/animations/Character/Resource/Animal/6008_Cat_A/ChrAnimTX_Cat_A_Nidl.tres`.
- **Chó vàng (`3100_NonDog001_Oth`)**: `assets/octopath/animations/Character/Resource/NPC/3100_NonDog001_Oth/ChrNpcTX_NonDog001_Oth_{Nidl,Nwlk}_LS.tres`.
- **Thỏ nâu (`6010_Rabbit_A`)**: `assets/octopath/animations/Character/Resource/Animal/6010_Rabbit_A/ChrAnimTX_Rabbit_A_Nidl.tres`.

Mèo và thỏ chưa có clip đi bộ riêng nên script tạo nhịp nhảy nhún nhẹ theo quãng đường di chuyển; chó vàng có sẵn cả đứng và đi.

### 3. Cưỡi ngựa

- **Ngựa nâu có yên (`3110_NonHorse001_Oth`)**
  - Đứng: `assets/octopath/animations/Character/Resource/NPC/3110_NonHorse001_Oth/ChrNpcTX_NonHorse001_Oth_Nidl_LS.tres` (27 frame, góc ngang `LS`).
  - Đi: `assets/octopath/animations/Character/Resource/NPC/3110_NonHorse001_Oth/ChrNpcTX_NonHorse001_Oth_Nwlk_LS.tres` (8 frame, góc ngang `LS`, tăng tốc độ phát `1,65x` khi giữ `Shift`).
  - Ngoài ra trong repo còn có `assets/octopath/animations/Character/Resource/Animal/6000_Horse/ChrAnmTX_horse_A_Nidl.tres` (đứng, 57 frame) và `ChrAnmTX_horse_A_Nslp_LS.tres` (ngủ, 1 frame) — script ưu tiên dùng bộ `3110_NonHorse001_Oth` vì có thêm animation bước chân.

### 4. Bóng chân & âm thanh

- Bóng chân dùng chung `assets/shaders/ground_shadow.gdshader`.
- Âm thanh chém/cắn, gọi đồng hành và tiếng vó ngựa trầm nhẹ được tổng hợp ngắn tại runtime bằng `AudioStreamWAV` (cùng cách làm với `scripts/sword_feedback.gd`), không tạo file asset mới.

## Asset ngựa còn thiếu (báo cáo để bổ sung sau)

Hiện tại repo **có ngựa nâu có yên góc ngang**, không bị thiếu hoàn toàn, nhưng còn thiếu các phần sau để cưỡi ngựa đẹp và đúng chuẩn 2.5D:

1. **Sprite ngựa phi nước đại (`Nrun` / gallop)** riêng — hiện tạm tăng `speed_scale` của clip đi bộ `Nwlk_LS`.
2. **Sprite ngựa góc trước/sau (`FR` / `BK`)** — hiện chỉ có góc ngang `LS`, script tự lật `flip_h` theo hướng trái/phải.
3. **Sprite nữ ronin ngồi trên lưng ngựa** — hiện tạm nâng sprite ronin lên vị trí yên/bàn đạp (`+0,56 m`) kèm nhún nhẹ và đặt ngựa lùi `0,08 m` theo trục camera để không che nhân vật.
4. **Âm thanh vó ngựa / tiếng hí** tách riêng (nếu muốn thay âm tổng hợp runtime).

## Cơ chế hoạt động & xử lý biên

- **Tìm mục tiêu**: quét hình cầu quanh người chơi trên physics layer `4` (`Enemies`), lọc node có `take_damage` và `health > 0` (vì `scripts/enemy.gd` không dùng group `"enemies"`). Kiểm tra tầm nhìn bằng raycast layer `1` (`World`) để không đánh xuyên tường.
- **Đội hình & chống kẹt**: đồng đội và thú cưng không tạo va chạm chặn người chơi; bám sàn bằng raycast, trượt quanh vật cản khi bị vướng. Nếu bị cách quá `14 m`, lệch độ cao quá `4 m`, hoặc khuất sau tường hơn `1,2 s` (khi vào nhà/hang), tự dịch chuyển về cạnh người chơi ở phía không vướng tường.
- **Ghi đè tốc độ khi cưỡi ngựa**: lưu `move_speed`/`run_speed` gốc ngay trước khi lên ngựa và khôi phục nguyên trạng khi xuống ngựa, khi gục ngã hoặc khi `_exit_tree()`. Tự xuống ngựa khi nhân vật gục để animation chết hiển thị sát sàn.
- **Hạn chế va chạm hình ảnh khi cưỡi**: nâng `Model/Sprite.position.y` thay vì `Model.position.y` để không xung đột với cơ chế làm mượt bậc thang trong `player.gd` và không làm lệch độ cao camera ở `octopath_city.gd`.
