# Nhật ký triển khai thiết kế

Nguồn: `D:\DATN_mobile_app\design_reference` (giải nén từ `Mobile-prototype.zip`). Ứng dụng Flutter dùng dữ liệu mẫu trong bộ nhớ; không kết nối dịch vụ y tế hay thanh toán thật.

## Vấn đề phát hiện và cách xử lý

| Vấn đề trong bản mẫu | Cách xử lý trong Flutter |
| --- | --- |
| HTML v2 mở thẳng màn hình đã đăng nhập, không thể xem luồng đăng nhập. | App bắt đầu tại màn hình đăng nhập demo. |
| Lịch ngày 29/10/2026 được đặt là lịch sắp tới dù ngày hiện tại của phiên làm việc là 31/10/2026. | Lịch sắp tới dùng ngày 06/11/2026; lịch cũ được giữ ở lịch sử. |
| Bệnh nhân có thể bấm chip để tự đổi trạng thái hàng đợi. | Trạng thái hàng đợi chỉ đọc; bệnh nhân chỉ làm mới và xem hướng dẫn. Hiện bộ dữ liệu mẫu chỉ có một lượt khám trong hàng đợi. |
| Trang chi tiết, thanh toán và chỉnh sửa hồ sơ vẫn hiển thị bottom navigation. | Chỉ giữ navigation ở năm tab chính. |
| Mã thẻ ngân hàng bị che một phần dù không có luồng lưu thẻ. | Chỉ mô tả phương thức thanh toán mô phỏng, không hiện dữ liệu thẻ. |
| Nhiều nút trong HTML chỉ hiện toast nhưng không có hành động thật. | Tạo luồng mô phỏng có phản hồi cho đăng ký/đặt lại mật khẩu; ẩn các mục chưa có chức năng. |
| Kiểm thử ở rộng 320px phát hiện logo đăng nhập và dòng cập nhật hàng đợi tràn ngang. | Cho khối chữ logo co giãn và cho dòng hàng đợi tự xuống hàng. |
| Bài test mặc định của Flutter vẫn gọi `MyApp` sau khi thay màn hình mẫu. | Thay bằng kiểm thử đăng nhập, thanh toán, hồ sơ và bố cục điện thoại nhỏ. |
| Chrome headless không tạo được ảnh thiết kế do lỗi GPU của môi trường Windows. | Đối chiếu HTML/CSS và xem ảnh chụp trực tiếp từ Android Emulator. |
| `flutter emulators --create` không nhận system image Android đã cài. | Dùng Android CLI tạo AVD `medium_phone`; máy ảo đã chạy được. |

## Giới hạn kiểm chứng

- Android có thể phân tích, chạy test và build trên máy Windows hiện tại.
- iOS cần macOS và Xcode để build và chạy iPhone Simulator; chưa thể xác nhận binary iOS trên máy này.
- Đăng nhập, hồ sơ, hàng đợi, thông báo và thanh toán chỉ có dữ liệu mẫu trong bộ nhớ. Thay đổi sẽ đặt lại khi đóng ứng dụng.
- Nút thêm lịch vào lịch hệ thống được ẩn vì chưa có tích hợp lịch thiết bị; không hiển thị một hành động giả.

## Kết quả kiểm tra ngày 31/10/2026

- `flutter analyze`: không có lỗi.
- `flutter test`: 5 bài kiểm thử đạt, gồm đăng nhập, màn hình 320px, payment state, payment flow và chỉnh sửa hồ sơ.
- `flutter build apk --debug`: thành công; APK ở `build/app/outputs/flutter-apk/app-debug.apk`.
- Android Emulator `medium_phone` (Android 36): cài APK, mở app, đăng nhập demo, xem trang Tổng quan và Hàng đợi thành công. Không có crash, `E/flutter` hoặc `RenderFlex` trong logcat.
- Ảnh runtime: `docs/previews/login-android.png`, `home-android.png`, `queue-android.png`.
- Chưa chạy iOS Simulator vì môi trường hiện tại là Windows; cần Mac và Xcode để xác nhận bản iOS.

## Thay đổi theo phản hồi

- Đã bỏ toàn bộ mục `Truy cập nhanh` khỏi màn hình Tổng quan theo ảnh người dùng đánh dấu. Điều hướng đến Lịch khám, Hàng đợi và Hóa đơn vẫn có ở thanh tab dưới.
- Kiểm tra sau thay đổi: `flutter analyze` không có lỗi; `flutter build apk --debug` thành công. Gradle có cảnh báo Android SDK XML phiên bản 4 trong khi một công cụ dòng lệnh chỉ hiểu đến phiên bản 3; cảnh báo chưa ảnh hưởng tới bản build.
- Hot reload khi attach vào app đang chạy báo nạp 0 thư viện, nên đã cài lại APK mới trên máy ảo. Đăng nhập demo và xác nhận bằng ảnh `docs/previews/home-no-quick-access-android.png` rằng màn hình Tổng quan kết thúc sau thẻ hóa đơn.
- Theo phản hồi tiếp theo, đã bỏ ghi chú demo và các chữ báo chưa có tính năng trên màn hình đăng nhập; `Quên mật khẩu?` và `Đăng ký` được hiển thị xanh, đậm và mở biểu mẫu mô phỏng. Các hàng menu chưa có tính năng trong trang Cá nhân được ẩn.
- Trong lúc kiểm tra, `flutter analyze` báo một nhắc nhở về dấu ngoặc của câu lệnh `if`; đã sửa và kiểm tra lại không còn lỗi. Bài kiểm thử mới ban đầu chọn sai danh sách cuộn trên màn hình đăng nhập; đã chỉ định đúng danh sách và chạy lại thành công.
- Kiểm tra sau chỉnh sửa: `flutter analyze` không có lỗi, 6/6 bài `flutter test` đạt, `flutter build apk --debug` thành công. Gradle in cảnh báo Java native access từ thư viện của Gradle; cảnh báo không ảnh hưởng bản APK.
- Đã cài APK mới trên Android Emulator, mở lại màn hình đăng nhập và xác nhận trực quan: không còn chữ `Sắp ra mắt` hoặc ghi chú demo; hai liên kết màu xanh, chữ đậm. Ảnh: `docs/previews/login-links-android.png`.
- Theo ảnh phản hồi, đã kéo hai liên kết trên trang đăng nhập lên bằng cách giảm khoảng trống sau nút đăng nhập từ 18 xuống 8 và khoảng trống giữa hai liên kết từ 42 xuống 32. Đã đối chiếu ảnh máy ảo tại `docs/previews/login-links-raised-android.png`; `flutter analyze`, 6/6 bài test và build APK debug đều đạt. Không phát sinh lỗi mới.
