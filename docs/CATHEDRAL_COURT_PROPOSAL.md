# Trạng thái bản dựng sân nhà thờ HD-2D

**CHỜ NGƯỜI DÙNG DUYỆT — chưa tích hợp runtime.**

Bản dựng triển khai theo bộ 18 ảnh đã nghiên cứu trong
[tài liệu tham khảo](REFERENCE_STUDY_2026-12-30.md), ưu tiên sân nhà thờ
chính diện và các góc hai bên. Bộ proposal được lưu cục bộ tại
`art_source/proposals/cathedral-court-hd2d-v1/`, chưa đưa vào Git theo quy tắc
duyệt asset của dự án. Tài liệu này ghi nhận phần đã thực hiện và giới hạn.

## Phần đã chuẩn bị

- Nguồn Blender và GLB cho sân rộng 22 m, mặt trước bán ellipse sâu 7,7 m,
  gờ viền nhiều lớp và lan can đá tiện chạy theo cung.
- Hệ móng với cột cao và bốn nhịp vòm rỗng; hai lối bậc bên hông rộng
  2,65 m, lan can mở ở đầu bậc, chiếu nghỉ dưới có trụ đỡ.
- Vách đá phân tầng, gờ gãy, cỏ/rêu, đá vụn và khe cấp nước cho thác.
- Ba texture tạo bằng imagegen: sân phiến chữ nhật, đường đá cuội và
  quảng trường phiến đa giác. Texture đá/cỏ dùng lại từ proposal rừng.
- Preview Godot tải model và vật liệu trong RAM, có sprite ronin, cây,
  nhà thờ/đèn hiện tại, ánh sáng chiều/tối, thác động và bọt chân thác.
- Bảy ảnh viewport 1280 × 800: sân trước/sau, hai góc bên, góc đêm và
  quảng trường trước/sau. Hình render bằng Godot, không phải concept AI.

## Kiểm tra thực tế

- Blender xuất `.blend`/`.glb` thành công; metadata: 5 mesh, 39.770 vertex,
  76.374 tam giác. Script tái sử dụng primitive hiện có trong
  `tools/build_city.py`, không thực thi các job export runtime của file đó.
- Đã kiểm tra cú pháp Python, parse GDScript, import editor và render
  shader/model bằng Godot Compatibility. Không chạy test tự động.
- Preview có collider trimesh để xem thử. Chưa xác minh hết đường đi,
  va chạm từng bậc, vật che, mọi mức zoom hoặc hiệu năng đa thiết bị.
- Chưa nối hai chiếu nghỉ dưới vào đường thành phố, chưa bật E vào đền
  trong preview, chưa thay `scenes/city.tscn` hay generator thành phố.
- Agy dừng trước khi trả file; model/preview được thực hiện trực tiếp
  bằng Blender/Godot cục bộ, chưa có review độc lập hoàn tất.

## Xem và tiếp tục

Từ thư mục dự án, chạy bộ proposal cục bộ:

```bash
godot --path . --script art_source/proposals/cathedral-court-hd2d-v1/preview.gd
```

WASD đi, cuộn chuột zoom, N đổi buổi, R về sân, Esc thoát. Trong thư mục
proposal có `REVIEW.md` ghi nguồn, lệnh dựng/render lại và ảnh đối chiếu.

Sau khi người dùng duyệt rõ ràng: nối đường và cao độ, dùng collider phù hợp,
giữ tương tác E, cập nhật generator, kiểm tra import rồi commit/push bộ asset
và phần runtime liên quan. Phần tài liệu tiến độ được commit riêng;
asset chờ duyệt tiếp tục ở máy cục bộ.
