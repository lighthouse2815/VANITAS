# Hướng dẫn làm việc với VANITAS

## Quy trình chung

- Trước khi sửa, đọc cấu trúc project, README, convention và implementation hiện tại.
  Tự tìm thông tin trong source, config và Git history trước khi hỏi người dùng.
- Tiếp tục công việc đã được giao; không hỏi lại quyền cho thao tác đã được cho phép.
- Giữ thay đổi nhỏ, tập trung, dễ review; không sửa phần không liên quan hoặc
  ghi đè thay đổi chưa commit của người khác.
- Ưu tiên công cụ, framework, thư viện và API ổn định đã có. Tái sử dụng logic
  hiện tại; không thêm dependency, abstraction hoặc wrapper cho việc đơn giản.
- Không tự thay kiến trúc lớn, database, framework hay dependency quan trọng.
  Nếu bắt buộc phải đổi, giải thích lý do trước. Giữ backward compatibility
  trừ khi người dùng cho phép breaking change.
- Tìm nguyên nhân gốc khi sửa lỗi. Không dùng code giả, placeholder hoặc TODO
  để báo hoàn thành, trừ khi người dùng yêu cầu scaffold/prototype.

## Kiểm tra và test

- **Không tự viết thêm hoặc chạy test tự động nếu người dùng chưa yêu cầu rõ.**
  Đây là lựa chọn trực tiếp của người dùng; áp dụng cả cho các worker/agy.
- Vẫn đọc lại diff và kiểm tra cú pháp, compile/build/import cần thiết.
  Với Godot, dùng `godot --headless --editor --path . --import` khi phù hợp.
- Không xóa test, bỏ validation hoặc vô hiệu hóa logic đúng để che lỗi.
  Nếu code thay đổi kiểu/API mà test cũ đang tham chiếu, chỉ cập nhật fixture
  liên quan khi cần; không tự mở rộng bộ test.
- Không coi công việc hoàn thành hoặc commit khi build đang lỗi do thay đổi
  vừa thực hiện, trừ khi người dùng yêu cầu rõ. Báo đúng kiểm tra đã làm và
  giới hạn chưa kiểm chứng; không báo đã test nếu chưa chạy.

## Chủ động dùng agy

- Người dùng đã cho phép **chủ động gọi CLI `agy`** cho công việc phù hợp:
  review độc lập, phân tích lỗi, hoặc triển khai phần việc có phạm vi rõ ràng.
  Không cần hỏi lại mỗi lần gọi. Không gọi chỉ để tạo thêm công việc.
- Dùng model có khả năng suy luận cao để ưu tiên chất lượng đầu ra. Đầu phiên,
  kiểm tra `agy models` và `agy --help`; truyền model và effort tường minh.
  Lựa chọn đã dùng thành công: `gemini-helium-xhigh` với `--effort xhigh`.
  Nếu model đó không còn được cung cấp, chọn model phù hợp có mức suy luận cao
  trong danh sách thực tế, không tự đoán tên hoặc âm thầm dùng mức thấp.
- Review dùng `--mode plan`; chỉ dùng `--mode accept-edits` khi đã giao phạm vi
  sửa file cụ thể. Đặt thời hạn hữu hạn bằng `--print-timeout` và báo blocker
  nếu CLI không thực hiện được. Không tự đổi cấu hình model toàn cục.
- Khi làm song song, phân chia file rõ ràng; không để hai bên sửa cùng file
  hoặc cùng thao tác Git index. Worker không commit/push, đổi branch, reset,
  stash, tự gọi thêm agent hoặc chạy test. Điều phối viên đọc diff, kiểm tra
  build/import cần thiết rồi commit/push từng phần hoàn chỉnh.
- Chỉ đọc và chuyển tiếp kết quả công khai; không công khai reasoning/thinking,
  credential hoặc log CLI thô. Không đưa dữ liệu nhạy cảm vào prompt.

## Asset

- Asset mới/chỉnh sửa được chuẩn bị trong `art_source/proposals/`, có bản xem
  trước và `REVIEW.md` ghi rõ **CHỜ NGƯỜI DÙNG DUYỆT**.
- Không tạo hoặc commit trang HTML xem trước cho asset (đặc biệt HTML nhúng ảnh
  base64) để tránh phình repo và lệch thống kê ngôn ngữ GitHub; dùng ảnh xem
  trước nhẹ (PNG/contact sheet) kèm `REVIEW.md` khi cần.
- Chỉ ghép proposal vào asset runtime và commit/push bộ hình sau khi người dùng
  duyệt rõ ràng trong cuộc chat chính. Việc cho phép gọi agy không thay thế
  việc duyệt asset. Không ghi đè hoặc xóa proposal đang có.
- Ưu tiên Aseprite/Blender đã có cho nguồn và xuất asset. Ảnh mới/chỉnh sửa
  dùng công cụ imagegen; nhạc mới dùng Sound khi khả dụng. Thiếu công cụ cần
  thiết thì báo blocker, không tạo asset giả để báo hoàn thành.
- Agent Sprite Forge đã cài cho Codex. Khi chạy script của bộ skill này,
  dùng `~/.local/share/agent-sprite-forge/.venv/bin/python` để có đúng dependency;
  xem `docs/SPRITE_FORGE.md` cho đường dẫn, cách gọi và giới hạn đã kiểm tra.

## Git và bàn giao

- Sau mỗi phần công việc độc lập, có ý nghĩa: kiểm tra thay đổi, chạy các check
  được phép ở trên, rồi tạo một commit riêng. Không gom việc không liên quan.
- Commit message ngắn, đúng nội dung, **tiếng Việt có dấu**; ưu tiên Conventional
  Commits (`feat:`, `fix:`, `refactor:`, `chore:`) theo convention hiện có.
- Repository có remote GitHub thì push commit lên remote tương ứng. Nếu chưa
  có remote hoặc chưa rõ remote nào cần dùng, hỏi người dùng trước khi push.
- Chỉ stage file thuộc phần việc đã hoàn chỉnh; không commit asset chờ duyệt,
  secret, credential, file môi trường nhạy cảm hoặc đầu ra tạm trong `.godot/`.
- Dùng biến môi trường hoặc cơ chế configuration cho thông tin nhạy cảm;
  không hard-code secret, password, token hoặc private key vào source.
- Không xóa dữ liệu, reset database, force push, rewrite history hoặc xóa branch
  khi chưa có yêu cầu rõ ràng.
- Khi xong, báo ngắn gọn: thay đổi, check/test thực tế, commit, push thành công
  hay không và vấn đề còn lại.
