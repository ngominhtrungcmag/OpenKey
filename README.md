
# [OpenKey](http://open-key.org)
### [Download bản mới nhất](https://github.com/tuyenvm/OpenKey/releases)
[![GitHub release](https://img.shields.io/github/v/release/tuyenvm/OpenKey.svg)](https://github.com/tuyenvm/OpenKey/releases/latest)

### Open source Vietnamese Input App for macOS - Bộ gõ tiếng Việt nguồn mở cho macOS.
Bộ gõ tiếng Việt mới cho macOS, sử dụng kỹ thuật `Backspace`. Loại bỏ lỗi gạch chân khó chịu ở bộ gõ mặc định. Hoàn toàn miễn phí và là nguồn mở, luôn cập nhật và phát triển.

### Mã nguồn của ứng dụng được mở công khai, minh bạch dưới giấy phép GPL. Điều này nghĩa là bạn hoàn toàn có thể tải mã nguồn về tự build, cải tiến theo mục đích của bạn. Nếu bạn tái phân phối bản cải tiến của bạn, thì nó cũng phải là mã nguồn mở và thông báo bản gốc là OpenKey.

### Lưu ý, khi sử dụng OpenKey, bạn nên tắt hẳn bộ gõ khác vì 2 chương trình bộ gõ sẽ xung đột nhau, dẫn đến thao tác không chính xác.

![Giao diện](https://raw.githubusercontent.com/tuyenvm/tuyenvm.github.io/master/images/openkey-main-control.png "Main UI")
![Giao diện](https://raw.githubusercontent.com/tuyenvm/tuyenvm.github.io/master/images/openkey-main-control-2.png "Main UI")
![Giao diện](https://raw.githubusercontent.com/tuyenvm/tuyenvm.github.io/master/images/openkey-main-control-3.png "Main UI")
![Menu](https://raw.githubusercontent.com/tuyenvm/tuyenvm.github.io/master/images/openkey-small-control.png "Menu bar")
![Gõ tắt](https://raw.githubusercontent.com/tuyenvm/tuyenvm.github.io/master/images/openkey-macro.png "Macro")
![Chuyển mã](https://raw.githubusercontent.com/tuyenvm/tuyenvm.github.io/master/images/openkey-convert-tool.png "ConvertTool")

## Hỗ trợ kiểu gõ
- Telex
- VNI
- Simple Telex

## Bảng mã thông dụng:
- Unicode (Unicode dựng sẵn).
- TCVN3 (ABC).
- VNI Windows.
- Unicode Compound (Unicode tổ hợp).
- Vietnamese Locale CP 1258.
- ...

## Tính năng:
- **Modern orthography** (On/Off) - Đặt dấu oà, uý thay vì òa, úy.
- **Quick Telex** (On/Off) - Gõ nhanh (cc=ch, gg=gi, kk=kh, nn=ng, qq=qu, pp=ph, tt=th).
- **Grammar check** (On/Off) - Kiểm tra ngữ pháp.
- **Spelling check** (On/Off) - Kiểm tra chính tả.
- **Restore key if invalid word** (on/off) - Phục hồi phím với từ sai.
- **Run on startup** (On/Off) - Chạy cùng macOS.
- **Gray menu bar icon** (On/Off) - Biểu tượng xám trên thanh menu phù hợp với chế độ Dark mode.
- **Switch input mode by shortcut key** - Đổi chế độ gõ bằng phím tắt tùy chọn.
- **Autocorrect fixed** (On/Off) - Sửa lỗi autocorrect trên trình duyệt như Chrome, Safari, Firefox, Microsoft Excel.
- **Underline issue fixed on macOS** (On/Off) - Sửa lỗi gạch chân trên macOS.
- **Tạm tắt kiểm tra chính tả bằng phím Ctrl** (On/Off) (Bản 1.5 về sau).
- **Tạm tắt OpenKey bằng phím Cmd/Alt** (On/Off) (Bản 2.0.1 về sau).
- **Cho phép dùng f z w j làm phụ âm đầu** (On/Off) (Bản 1.5 về sau).
- **Gõ tắt phụ âm đầu: f->ph, j->gi, w->qu** (On/Off) (Bản 1.6 về sau).
- **Gõ tắt phụ âm cuối: g->ng, h->nh, k->ch** (On/Off) (Bản 1.6 về sau).
- **Hiện biểu tượng trên thanh Dock** (On/Off) (Bản 2.0.1 về sau). Bấm vào icon trên thanh Dock sẽ mở nhanh Bảng điều khiển.
- **Macro** - Tính năng gõ tắt vô cùng tiện lợi. Gõ tắt của macOS chỉ hỗ trợ 20 ký tự, còn OpenKey không giới hạn ký tự.
- **Chuyển chế độ thông minh:** (On/Off) (Bản 1.2 về sau) - Bạn đang dùng chế độ gõ Tiếng Việt trên ứng dụng A, bạn chuyển qua ứng dụng B trước đó bạn dùng chế độ gõ Tiếng Anh, OpenKey sẽ tự động chuyển qua chế độ gõ Tiếng Anh cho bạn, khi bạn quay lại ứng dụng A, OpenKey tất nhiên sẽ chuyển lại chế độ gõ tiếng Việt, rất cơ động.
- **Viết Hoa chữ cái đầu câu** (On/Off) (Bản 1.2 về sau) - Khi gõ văn bản dài, đôi khi bạn quên ghi hoa chữ cái đầu câu khi kết thúc một câu hoặc khi xuống hàng, tính năng này sẽ tự ghi hoa chữ cái đầu câu cho bạn, thật tuyệt vời.
- **Chế độ “Gửi từng phím”:** (On/Off) (Bản 1.1 về sau) mặc định dùng kỹ thuật mới gửi dữ liệu 1 lần thay vì gửi nhiều lần cho chuỗi ký tự, nên nếu có ứng dụng nào không tương thích, hãy bật tính năng này lên, mặc định thì nên tắt vì kỹ thuật mới sẽ chạy nhanh hơn.
- **Cập nhật tự động:** (Bản 1.3 về sau) tính năng hỗ trợ cập nhật phiên bản OpenKey mới nhất mỗi khi mở OpenKey hoặc tự check trong phần mục Giới thiệu.
- **Công cụ chuyển mã:** (Bản 1.4 về sau) hỗ trợ chuyển mã qua lại văn bản, thích hợp cho việc chuyển đổi văn bản cũ viết bằng VNI, TCVN3 qua Unicode,... Hỗ trợ cấu hình phím tắt chuyển mã nhanh, bảng cấu hình tùy chọn chuyển mã.
- **Tự ghi nhớ bảng mã theo ứng dụng:** (Bản 2.0.1 về sau) Phù hợp cho các bạn dùng Photoshop, CAD,... với các bảng mã VNI, TCVN3. OpenKey tự ghi nhớ ứng dụng nào dùng bảng mã nào để lần sau sử dụng Photoshop, CAD,... OpenKey có thể tự chuyển sang bảng mã đó.
- **Cảnh báo Secure Input trên macOS:** (Bản 2.0.6 về sau) Tự động phát hiện khi cơ chế Secure Input của macOS đang chặn bộ gõ (kết hợp `IOKit`, quét ô mật khẩu `AXSecureTextField` qua Accessibility và ghi nhớ ứng dụng kích hoạt ban đầu để bắt đúng thủ phạm kể cả khi macOS báo nhầm `loginwindow`). Hiển thị biểu tượng `⚠` trên thanh menu bar, banner cảnh báo không cướp focus và nút mở thẳng cửa sổ ứng dụng đang giữ ô mật khẩu.
- Khi dùng lệnh **Thoát & mở lại** ứng dụng đang giữ Secure Input, hộp thoại cảnh báo mất nội dung chưa lưu. **Huỷ** là lựa chọn mặc định; chỉ chọn rõ **Thoát & mở lại** mới tiếp tục.
- **Tự phục hồi Event Tap & tương thích Chrome Remote Desktop:** (Bản 2.0.6 về sau) Tự động kích hoạt lại `CGEventTap` khi bị timeout/wake, giữ độ ưu tiên thấp độ trễ (`NSActivityLatencyCritical`), và tránh lỗi đóng băng/hiện thông báo ngắt kết nối khi gõ có dấu qua Chrome Remote Desktop.
- ...


[Changelog](https://github.com/tuyenvm/OpenKey/blob/master/CHANGELOG.md)

## Gợi ý chính tả bằng AI trên macOS 26 trở lên

Tính năng mặc định tắt. Trong menu OpenKey, mở **Gợi ý chính tả bằng AI**, chọn chế độ rồi bật **Cho phép trong** cho từng ứng dụng. OpenKey chỉ đọc đoạn ngắn trong tài liệu TextEdit đã lưu hoặc vùng soạn tin nhắn Zalo đã xác minh. Ứng dụng chưa được cho phép, trường nhập chưa xác minh và Secure Input đều chặn việc đọc.

Trong Bảng điều khiển, nút **Gợi ý AI…** mở các tùy chọn; tính năng chỉ gợi ý, không tự sửa văn bản. Menu AI hiển thị lý do khi đang tắt, ứng dụng không được hỗ trợ hoặc chưa cấp phép, hoặc Secure Input đang chặn kiểm tra. Khi không có gợi ý lúc gõ, menu cũng ghi rõ trạng thái thay vì im lặng.

- Để kiểm tra thủ công, bôi đen một đoạn ngắn và chọn **Kiểm tra văn bản đã chọn…**.
- Các chế độ khi gõ lần lượt xét lỗi đã biết ở từ cuối, chính tả và dấu ở từ cuối, hoặc nhiều từ theo ngữ cảnh. Chọn **Xem gợi ý khi gõ…** để xem kết quả còn hiệu lực.
- Mọi chế độ đều đưa ra gợi ý. Chỉ nút **Sao chép đề xuất** mới ghi vào bộ nhớ tạm để bạn tự dán. OpenKey không lưu hay ghi nhật ký nội dung. Gợi ý dùng mô hình cần Apple Intelligence trên thiết bị hỗ trợ tiếng Việt.

Chạy `bash Tests/run-ai.sh` để kiểm tra bằng dữ liệu giả lập. Khi đo trên thiết bị, dùng mẫu văn bản giả trong trình soạn thảo thử nghiệm. Trong Instruments, lọc signpost theo subsystem `org.openkey` và category `AIProofreading` để xem thời gian AX, tra từ điển, phản hồi mô hình và sự kiện hủy. Các signpost chỉ chứa tên sự kiện và thời gian.

## Cài đặt:
**Cài đặt thủ công:**  
Tải bản OpenKey mới nhất từ [đây](https://github.com/tuyenvm/OpenKey/releases/latest), mở file `dmg` ra rồi kéo thả `OpenKey.app` vào thư mục `Application`.

**Cài bằng Homebrew:** (by nhymxu)  
Nếu chưa cài Homebrew, mở terminal, nhập:
```
$ /usr/bin/ruby -e "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/master/install)"
```

Kiểm tra phiên bản OpenKey:
```
$ brew info --cask openkey
```
Gõ lệnh sau để homebrew tự cài OpenKey cho bạn:
```
$ brew install --cask openkey
```

Để update phiên bản mới nhất của OpenKey
```
$ brew upgrade --cask openkey
```

## Note - Lưu ý:
OpenKey cần cấp quyền, vào *System Preferences -> Security & Privacy -> Accessibility*, kích hoạt `OpenKey.app`. **Không tắt nó khi đang dùng OpenKey**.
![Guide](https://raw.githubusercontent.com/tuyenvm/tuyenvm.github.io/master/images/openkey-guide.png "Accessibility").

**Khi thấy biểu tượng `⚠` cạnh OpenKey trên thanh menu bar (Secure Input):**  
macOS tự động chặn mọi bộ gõ dùng `CGEventTap` khi có một cửa sổ đang focus vào ô nhập mật khẩu (ví dụ tab đăng nhập trên Chrome/trình duyệt), Terminal bật *Secure Keyboard Entry*, hoặc `loginwindow` bị kẹt sau khi mở khóa. Bấm vào banner cảnh báo hoặc chọn **→ Mở cửa sổ ...** trong menu OpenKey để nhảy tới ứng dụng đang chặn, click ra ngoài ô mật khẩu (hoặc đóng tab đó) là OpenKey sẽ gõ tiếng Việt lại ngay lập tức.

## Tác giả
- Mai Vũ Tuyên.
- Mọi góp ý, gửi cho mình qua maivutuyen.91@gmail.com  
- Fanpage: [https://www.facebook.com/OpenKeyVN](https://www.facebook.com/OpenKeyVN)

## Liên kết
- [OpenKey cho Windows, xem chi tiết tại đây](https://github.com/tuyenvm/OpenKey/tree/master/Sources/OpenKey/win32)
- [OpenKey cho Linux (đang phát triển)](https://github.com/tuyenvm/OpenKey/tree/master/Sources/OpenKey/linux)
## Một điều nhỏ nhoi
Đừng quên ủng hộ tác giả bằng cách mua ly cafe cho tác giả tỉnh ngủ nhé:  
[Buy me a coffee ^^](https://tuyenvm.github.io/donate.html)  
[Redbull cũng được ^^](https://paypal.me/tuyenmai)  
Hoặc trực tiếp qua ví momo:   
![Donate by momo](https://tuyenvm.github.io/images/momo.png "Momo").   

Cảm ơn các bạn rất nhiều.
