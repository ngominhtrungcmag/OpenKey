# Checklist triển khai AI sửa lỗi OpenKey

Thực hiện theo thứ tự trong [plan.md](plan.md).

- [ ] Thử Foundation Models và xác minh macOS 13–25 không bị ảnh hưởng. Đã thử trên macOS 27.3 với Xcode và SDK 27.2. Binary khai báo macOS tối thiểu 13.0 và weak-link Foundation Models. Còn kiểm tra trên macOS cũ và hai trạng thái Apple Intelligence tắt hoặc mô hình chưa sẵn sàng.
- [x] Thêm cấu hình AI, bridge Swift và luồng xem gợi ý thủ công. Có Bỏ qua và Sao chép đề xuất.
- [ ] Kết nối gợi ý với từ vừa hoàn tất và xử lý bất đồng bộ. Đã nối tại phím Space sau khi engine xử lý từ và bỏ qua macro. Đọc các ô nhập văn bản tương thích Accessibility, với bảng mã Unicode dựng sẵn hoặc tổ hợp. Còn kiểm tra qua app thực tế, Telex, VNI, macro, chuyển focus và phản hồi chậm.
- [ ] Thêm bộ lọc Việt–Anh, nội dung kỹ thuật, Secure Input và thay thế an toàn. Đã thêm bộ lọc và các chốt kiểm tra trước khi đọc, gọi mô hình và hiện gợi ý. Đã thử thay thế và Cmd+Z trong TextEdit.
- [ ] Đã kiểm tra UTF-16, hàng đợi và Cmd+Z với deployứ → deploy trong TextEdit. Còn kiểm tra chuyển focus trong lúc ghi.
- [ ] Build Debug và Release, kiểm tra macOS 13/15/26+ theo khả năng môi trường. Hai cấu hình build thành công. Còn kiểm tra tương thích và luồng giao diện đầu cuối.

## Kiểm tra cục bộ

```sh
cat Sources/OpenKey/macOS/ModernKey/OpenKeyAI.swift tasks/check-ai.swift > /tmp/openkey-ai-checks.swift
xcrun swift /tmp/openkey-ai-checks.swift --model
```

Bỏ `--model` để chỉ chạy assertions. Script chỉ dùng văn bản mẫu cố định.

Trên macOS 27.3, bộ 65 ca đạt 65/65, gồm 29 câu giữ nguyên. Kết quả kết hợp mô hình và quy tắc cục bộ. Bản Release đã sửa “căm ơn ban” trong TextEdit và “Tôi thich đọc sach” trong NSTextField của ứng dụng thử nghiệm khi nhận Space ở mức Mạnh. Script trả mã 1 nếu có ca sai, mã 2 nếu thiếu mô hình hoặc tiếng Việt. Bộ kiểm tra cố định có thêm 160 tổ hợp ngữ cảnh và 96 tổ hợp định dạng, kèm ca biên UTF-16, từ kỹ thuật và đầu ra không hợp lệ. TextEdit kiểm tra vùng chọn 0, 1, 239, 240, 241 và việc bỏ yêu cầu cũ khi di chuyển con trỏ.

Kiểm tra tích hợp cần quyền Trợ năng và quyền điều khiển TextEdit. Không gõ hoặc chuyển cửa sổ trong khi chạy. Script dùng tài liệu tạm và mô phỏng tín hiệu kết thúc từ tại bridge Swift.

```sh
cat Sources/OpenKey/macOS/ModernKey/OpenKeyAI.swift tasks/check-ai-textedit.swift > /tmp/openkey-ai-textedit.swift
xcrun swift /tmp/openkey-ai-textedit.swift -AIProofreadingMode 2
```
