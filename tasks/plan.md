# Kế hoạch sửa lỗi tiếng Việt và tiếng Anh bằng AI trong OpenKey

Phạm vi là OpenKey trên macOS. Triển khai tuần tự theo checklist trong tài liệu này, kiểm thử từng bước và giữ thay đổi cục bộ theo AGENTS.md.

## Hành vi cần đạt

- Giữ deployment target macOS 13. Trên macOS 13–25, bộ gõ hoạt động như hiện tại và tùy chọn AI được ẩn.
- Trên macOS 26+, thêm **Sửa lỗi bằng AI** trong bảng điều khiển và lối truy cập nhanh từ menu bar. Chế độ mặc định là **Tắt**, kế đến là **Chỉ gợi ý** và **Tự sửa lỗi rõ ràng**. Chỉ mở chế độ tự sửa khi đã kiểm chứng khả năng thay thế và hoàn tác.
- Chạy bằng mô hình hệ thống Apple Foundation Models trên thiết bị. Khi mô hình chưa sẵn sàng, bị tắt hoặc chưa hỗ trợ tiếng Việt, hiển thị nguyên nhân và tiếp tục dùng bộ gõ hiện tại. Với văn bản trộn Việt–Anh, kiểm tra khả năng thực tế của mô hình trước khi bật tự sửa.
- Sửa lỗi chính tả, lỗi đặt dấu và phần Telex/VNI còn sót. Dùng ngữ cảnh ngắn để xử lý từ tiếng Việt thiếu dấu hoặc từ tiếng Anh bị OpenKey thêm dấu nhầm. Giữ nguyên văn phong và nội dung còn lại.
- Người dùng có thể yêu cầu kiểm tra đoạn ngắn đã chọn, xem gợi ý, áp dụng hoặc bỏ qua. Khi bật kiểm tra trong lúc gõ, chỉ xét từ vừa kết thúc cùng một ít ngữ cảnh đã gõ.

| Đầu vào | Kết quả mong đợi |
| --- | --- |
| Anh ấy đả gửi tài liệu | Anh ấy đã gửi tài liệu |
| Tôi đi làm vào buổi sang | Tôi đi làm vào buổi sáng |
| tình yêu quê huong | tình yêu quê hương |
| Tôi đang deployứ ứng dụng | Tôi đang deploy ứng dụng |
| Tôi đã test thử feature này | Giữ nguyên |
| Gửi file report.pdf tới a@example.com | Giữ nguyên tên file và email |
| mai mình gặp Minh | Bảo toàn tên riêng. Trường hợp mơ hồ chỉ hiện gợi ý |

## Quyết định kỹ thuật

- `Engine.cpp` có `checkSpelling()` và nhánh khôi phục phím khi gặp `isWordBreak()`. Dùng luồng này để tìm điểm lấy từ đã hoàn tất, triển khai phần điều phối macOS ở `ModernKey/OpenKey.mm`. Lỗi trộn Việt–Anh có thể lọt qua kiểm tra chính tả hiện tại, vì vậy cần thử cả từ có dấu khả nghi mà engine đã chấp nhận.
- Đặt cầu nối Objective-C/Swift và lời gọi mô hình trong target macOS. Dùng kiểm tra phiên bản trước khi gọi bridge, đánh dấu API Swift theo phiên bản và kiểm tra weak linking trong binary. Kiểm chứng mô hình khả dụng khi chạy. Nếu pipeline phát hành dùng SDK cũ, kiểm tra đường build vô hiệu hóa AI hoặc cập nhật SDK build, với deployment target vẫn là 13.
- Gọi mô hình bất đồng bộ ngoài callback bàn phím. Chỉ giữ ngữ cảnh ngắn trong bộ nhớ, giới hạn kích thước và số yêu cầu đồng thời. Hủy hoặc bỏ phản hồi cũ khi người dùng tắt AI, chuyển ứng dụng hoặc thay đổi vùng đang sửa. Không ghi văn bản hoặc phản hồi AI vào log và không dùng dịch vụ mạng.
- Kiểm tra Secure Input và ô mật khẩu trước khi đọc hoặc gửi văn bản cho mô hình, rồi kiểm tra lại trước khi áp dụng. Loại URL, email, đường dẫn, tên file, mã, lệnh Terminal và từ đã được bảo vệ khỏi đầu vào của mô hình khi nhận diện được. Kiểm tra đầu ra vẫn giữ nguyên các phần được bảo vệ.
- Mỗi gợi ý chỉ được sửa phạm vi đã chụp. Trước khi ghi, xác minh ứng dụng, trường, phạm vi và văn bản gốc vẫn khớp. Đo phạm vi theo UTF-16 khi giao tiếp với Accessibility và kiểm tra ranh giới ký tự tổ hợp. Chỉ dùng phương thức thay thế đã xác minh có thể hoàn tác bằng Cmd+Z. Nếu ứng dụng thiếu API cần thiết, hiển thị gợi ý để người dùng tự áp dụng.
- Chế độ tự sửa dựa vào quy tắc có thể kiểm thử, ví dụ đối chiếu với từ tiếng Anh hợp lệ và bằng chứng từ biến đổi của bộ gõ. Điểm tự báo của mô hình chỉ là thông tin phụ. Trường hợp nhiều đáp án, tên riêng hoặc từ có thể hợp lệ ở cả hai ngôn ngữ chỉ hiển thị gợi ý.

## Checklist triển khai

### 1. Thử mô hình và tương thích hệ điều hành

- [ ] Thêm bridge Swift vào target macOS và thử Foundation Models trên máy có Apple Intelligence. Ghi phiên bản SDK, trạng thái mô hình và kết quả mẫu Việt–Anh.
- [ ] Xác minh binary dùng weak linking và chạy được trên macOS 13. Kiểm tra cả trường hợp Apple Intelligence tắt và mô hình chưa sẵn sàng.

Điểm vào là `Sources/OpenKey/macOS/OpenKey.xcodeproj/project.pbxproj` và file Swift mới trong `ModernKey`. Bước này chạy độc lập. Nếu môi trường thiếu máy hỗ trợ, ghi rõ phần chưa xác minh trước khi mở chế độ tự sửa.

### 2. Cho phép yêu cầu gợi ý và áp dụng thủ công

- [ ] Sau bước 1, thêm tùy chọn mặc định tắt, lưu chế độ trong cấu hình OpenKey và thêm lệnh kiểm tra văn bản đã chọn. Vị trí dự kiến là `AppDelegate.m`, `ViewController.m` và giao diện bảng điều khiển.
- [ ] Hiển thị văn bản gốc và đề xuất. Người dùng có thể bỏ qua hoặc áp dụng sau khi xác minh lại vùng chọn. Thử trong TextEdit hoặc Ghi chú, gồm Cmd+Z và ứng dụng thiếu khả năng ghi an toàn.

**Mốc kiểm tra** — Build thành công. Luồng chọn, gợi ý và bỏ qua hoạt động. Xác nhận Secure Input và chế độ tắt chặn lời gọi mô hình.

### 3. Gợi ý khi kết thúc từ

- [ ] Sau bước 2, lấy từ hoàn tất trong nhánh kết thúc từ của `OpenKey.mm`. Kiểm tra vị trí lấy dữ liệu trước và sau khi engine khôi phục phím để mô hình nhận đúng từ người dùng nhìn thấy.
- [ ] Dùng mô hình giả để thử đầu ra hợp lệ, lỗi, phản hồi chậm, hai yêu cầu liên tiếp và chuyển focus giữa lúc xử lý. Chạy bảng ca kiểm thử bên trên cùng Telex, VNI, macro và Unicode tổ hợp. Kiểm tra bộ gõ vẫn phản hồi khi mô hình chậm.

### 4. Mở tự sửa cho các trường hợp đã kiểm chứng

- [ ] Sau bước 3, áp dụng tự sửa cho nhóm lỗi có quy tắc bảo thủ và phép thay thế đã kiểm chứng. Thử từ tiếng Anh bị thêm dấu trong câu Việt–Anh, từ mơ hồ và tên riêng. Yêu cầu Cmd+Z khôi phục đúng văn bản gốc trong ứng dụng hỗ trợ.
- [ ] Thử người dùng gõ tiếp, nhấn Backspace, đổi ứng dụng, đổi bảng mã hoặc chuyển sang ô mật khẩu trước khi phản hồi về. Xác nhận gợi ý cũ không ghi đè chữ mới.

**Mốc nghiệm thu** — Build Debug và Release, chạy bộ gõ trên macOS 13 hoặc 15 và chạy tính năng AI trên macOS 26+. Ghi hệ điều hành, ứng dụng đã thử và phần chưa kiểm chứng. Tính năng tự sửa chỉ mở khi đạt tiêu chí về vùng thay thế, hoàn tác và bảo toàn nội dung kỹ thuật.

## Lệnh build kiểm tra

```sh
xcodebuild -project Sources/OpenKey/macOS/OpenKey.xcodeproj \
  -scheme OpenKey -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

Dùng `-configuration Release` để kiểm tra bản Release. Kết quả build kiểm tra trình biên dịch và liên kết. Kiểm tra tương thích, hỗ trợ ngôn ngữ và Cmd+Z cần chạy ứng dụng thực tế.

## Tài liệu API

- [Apple Foundation Models](https://developer.apple.com/documentation/foundationmodels)
- [SystemLanguageModel](https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel)
