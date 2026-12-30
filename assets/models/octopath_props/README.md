# Đạo cụ từ bản game OCTOPATH TRAVELER II cục bộ

42 mẫu GLB, đã nhúng texture màu: 5 thùng gỗ/giá đỡ, 3 hòm,
13 mẫu hoa/lá và 21 mẫu đèn. `manifest.json` lưu tên nguồn và texture.
Đơn vị mét; giữ kích thước xuất từ UE Viewer. Hoa đứng được xoay để mặt
chính hướng về camera của VANITAS. Mở `scenes/octopath_props_gallery.tscn`
để xem toàn bộ; `scenes/octopath_market_props.tscn` dùng một phần quanh chợ.

Nguồn là gói `Octopath_Traveler2-WindowsNoEditor.pak` do người dùng cung cấp
trong thư mục Downloads, phiên bản game ghi trên thư mục là v1.1.0.
Chỉ xử lý dữ liệu hình ảnh không mã hóa; không lấy nhạc, tiếng nói hay code.
Asset gốc vẫn thuộc chủ sở hữu tương ứng; việc chuyển đổi không cấp quyền
phát hành lại hoặc giấy phép của VANITAS cho các asset này.

## Tái xuất

1. Dùng repak v0.2.3 để lấy các thư mục dưới
   `Octopath_Traveler2/Content/Environment/Resource/Object/`:
   `EnvObj_Barrel`, `EnvObj_Box`, `EnvObj_Flower`, `EnvObj_Lamp`.
2. Dùng UE Viewer, tùy chọn `-export -game=ue4.27 -gltf -png`, xuất
   các file đã lấy sang thư mục tạm bên ngoài repository.
3. Chạy từ gốc dự án:

   ```bash
   blender --background --factory-startup --python-exit-code 1 \
     --python tools/import_octopath_props.py -- /duong/dan/thu-muc-xuat
   godot --headless --editor --path . --import
   ```

Không đưa `.pak`, `.uasset`, `.uexp`, `.ubulk` hay công cụ tải về vào Git.
Pipeline dùng [repak](https://github.com/trumank/repak) và
[UE Viewer](https://github.com/gildor2/UEViewer), rồi đóng gói bằng Blender.

## Giới hạn

Material dùng màu gốc với roughness cố định, không tái tạo shader Unreal,
normal map, emissive, hiệu ứng ngọn lửa hoặc ánh sáng động của game gốc.
Một số đèn là bộ phận để lắp ghép; không có logic tự chiếu sáng.
Các bản GLB riêng không có collision; scene khu chợ có collision đơn giản
cho thùng, hòm và chậu hoa đang sử dụng.
