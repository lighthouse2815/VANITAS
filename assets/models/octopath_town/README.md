# Bộ prefab thị trấn Octopath cho VANITAS

15 prefab dựng từ thư viện đã chuyển: bốn kiểu nhà đá mái ngói, đài phun,
quầy hàng, xe hàng, ghế, cây, thùng/hộp, hoa và giỏ hàng hóa. sources.json
lưu scene nguồn, góc quay và kích thước đích; dimensions.json ghi kích thước
thực sau chuẩn hóa. Mesh, UV và texture nguồn không bị sửa.

Prefab giữ tham chiếu scene glTF/normal/environment hiện có, không sao chép
hình học. Pivot nằm giữa mặt bằng ở cao độ chân. Tỷ lệ đồng đều theo cạnh
lớn nhất X/Z; nhà quay mặt về +Z để thấy mặt tiền từ camera chơi. Có collider
box cho phần thân hoặc cylinder cho thân cây; không dùng collider mái/tán lá.
Các nhà là cảnh quan đóng, chưa có nội thất hoặc cửa tương tác riêng.

Dựng lại: chép sources.json vào một proposal mới thành kit-plan.json rồi chạy
`godot --headless --path . --script tools/build_octopath_townkit.gd -- res://art_source/proposals/NEW_NAME/kit-plan.json`.
Xem bản render trước khi đưa các prefab đã xuất vào thư mục runtime này.
