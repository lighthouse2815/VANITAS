# VANITAS — Bản test web đấu boss Subaru

Bản front-end thuần **HTML5 Canvas 2D + Vanilla JS/CSS** (không framework, không bundler, không WASM), tối ưu tải nhanh và chạy mượt 60/120 FPS để test riêng trận đấu boss **Subaru** tại Đền Tro.

- **Tổng tài nguyên ảnh + metadata:** ~`1.4 MB` (`ronin_atlas.png`, `ronin_atlas.json`, `subaru.png`, `invisible_providence.png`).
- **Không dùng asset trích từ Octopath:** nền đấu trường Đền Tro, cột đá, cửa kính màu và chậu lửa được vẽ procedural trên offscreen canvas 1 lần duy nhất mỗi khi đổi kích thước màn hình.
- **Tối ưu hiệu năng:** fixed-timestep `60 Hz` kèm nội suy khung hình cho màn `120/144 Hz`, input buffer `140 ms`, sprite atlas 8 hướng gộp 1 ảnh duy nhất, tint canvas tái sử dụng (không dùng `ctx.filter`), pool hạt và popup không tạo rác GC, cập nhật DOM chỉ khi giá trị thay đổi.

## Chiêu thức đã port từ `scripts/subaru.gd`

- **Invisible Providence:** báo làn tím-đỏ trên sàn, mở thêm 1 bàn tay xòe góc `20°` sau mỗi mốc mất `100 HP`.
- **Unseen Grip:** kéo khi người chơi đứng yên `≥ 2s` hoặc vừa uống thuốc (nếu trí nhớ vòng trước ghi nhận).
- **Despair:** dịch chuyển đón đầu khi người chơi chạy trốn.
- **Feint / False Opening!:** giả vờ choáng dưới `50% HP`, áp sát sẽ bị phản công `0.35s`.
- **Shamak:** phủ sương mù tối quanh người chơi và làm lệch hướng chém.
- **Minya:** bắn tinh thể tím đón đầu hướng lăn, trúng đòn hóa pha lê khóa chân `0.85s`.
- **Deadly Adaptation:** đọc đòn lặp (`4` lần, còn `3` lần nếu trùng đòn quen), né chéo rồi phản công Minya.
- **E.M.M:** khiên lục giác miễn nhiễm `1.5s` sau mỗi `250` sát thương (hồi `12s`).
- **Dragon Blood & Cuồng nộ:** hồi `10 HP/s`; dưới `50% HP` tăng tốc độ và rút ngắn windup/recover.
- **Return by Death:** khi hạ gục Subaru, phát câu trối và tua ngược khung hình trận đấu, lưu trí nhớ (`localStorage`) cho vòng lặp sau.

## Phím điều khiển

- **WASD / Mũi tên:** di chuyển (giữ **Shift** chạy nhanh).
- **Chuột trái / J:** chém liên trảm 3 nhịp (100% / 125% / 175%).
- **Chuột phải / K:** đỡ & phản đòn (`0.22s`).
- **Q:** Nguyệt trảm (`250%` sát thương, tầm rộng).
- **Space (khuyên dùng trên web) / Ctrl:** lăn né (né hoàn hảo `0.12s` đầu giúp hồi lăn ngay & **×2** đòn thường tiếp theo). Dùng **Space** để tránh trình duyệt bắt phím tắt `Ctrl+W`/`Ctrl+S`/`Ctrl+R`; nếu muốn dùng **Ctrl** thoải mái, bấm **Toàn MH** (khóa phím trên Chrome/Edge).
- **E:** uống thuốc hồi `35 HP` (tối đa 3 bình mỗi vòng).
- **F:** rút/tra kiếm khi đứng yên (kích hoạt thoại khi đang giao tranh).
- **1 / 2 / 3:** đổi thế kiếm (**Liệt Hỏa**, **Thanh Tuyền**, **Tật Phong**).
- **M:** bật/tắt âm thanh · **R:** chơi lại vòng.
- Trên màn hình cảm ứng: joystick trái và các nút hành động tự hiện.

## Chạy cục bộ, tạo lại atlas & deploy Cloudflare Pages

```bash
# Chạy cục bộ
python3 -m http.server 8080 --directory web/subaru-boss

# Tạo lại atlas ronin (cần Pillow)
~/.local/share/agent-sprite-forge/.venv/bin/python web/subaru-boss/build_atlas.py

# Deploy lên Cloudflare Pages
npx wrangler pages deploy web/subaru-boss --project-name vanitas-subaru-test
```
