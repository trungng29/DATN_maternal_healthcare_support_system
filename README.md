# Tâm An Hospital · Ứng dụng bệnh nhân

Ứng dụng Flutter cho bệnh nhân kết nối Kong Gateway. Bản Android mới nhất đã được kiểm tra trên máy ảo với phiên demo. Xem [nhật ký triển khai](./IMPLEMENTATION_LOG.md) để biết phạm vi kiểm thử.

| Mục | Chức năng |
| --- | --- |
| Tổng quan | Đặt khám, xuất trình mã hẹn, theo dõi lượt khám, xem hồ sơ lần khám, giờ thuốc tiếp theo, cẩm nang và trợ lý Tâm An. |
| Lịch khám | Danh sách, lọc trạng thái, lịch tuần, tiếp tục bản nháp, thông tin lịch hẹn, phiếu kết quả khám bệnh, tệp cận lâm sàng, đơn thuốc và hóa đơn theo lần khám. |
| Cá nhân | Cập nhật hồ sơ, ảnh đại diện, liên hệ khẩn cấp, đổi mật khẩu và đăng xuất. |

Mở một lịch hẹn để xem thông tin người khám, bác sĩ, phòng, các mốc tiếp nhận và từng hóa đơn gắn với lịch đó. Trong **Kết quả khám bệnh**, chạm tên phiếu hoặc dịch vụ để mở tài liệu. Chẩn đoán và chỉ số nằm trong phiếu khám. Kế hoạch chăm sóc và đơn thuốc hiển thị khi có dữ liệu. Thông báo thanh toán mở thẳng lịch hẹn liên quan.

Giá tạm tính lấy từ danh mục và cộng phụ phí theo hạng bác sĩ như web. Khi web thay đổi phụ phí, cần cập nhật `BookingQuote.rankFees`. Máy chủ quyết định giá của lịch và hóa đơn. Bản nháp chỉ tồn tại trong phiên hiện tại.

Trợ lý sử dụng phiên khách riêng, không tự đính kèm hồ sơ. Bản debug mặc định kết nối `http://10.0.2.2:8000` trên máy ảo Android và `http://localhost:8000` trên iOS Simulator. Có thể đặt `--dart-define=CHATBOT_BASE_URL=https://...` khi build. Bản phát hành yêu cầu HTTPS cho cả gateway và chatbot. Lịch dùng thuốc tính theo giờ Việt Nam. Trên Android, mở **Chi tiết lịch khám → Đơn thuốc → Đặt/Sửa lịch dùng thuốc**, bật **Nhắc thuốc trên thiết bị này**, cho phép thông báo và báo thức chính xác rồi lưu. Tùy chọn áp dụng cho mọi lịch thuốc của tài khoản trên máy này. Khi thiếu quyền báo thức chính xác, Android có thể báo muộn. Máy ở chế độ im lặng hoặc Không làm phiền có thể không phát âm thanh. App chỉ đặt 400 mốc gần nhất và bổ sung khi đồng bộ lại. Các mốc trùng giờ dùng chung một thông báo. Đăng xuất sẽ tắt nhắc trên máy, giữ lịch trên tài khoản. Trên iOS hiện chỉ có lịch trong ứng dụng.

Khi ứng dụng đang mở, app nghe hai luồng SSE riêng cho lịch khám và hộp thư, tự kết nối lại và kiểm tra dự phòng mỗi 15 giây. Khi có số được gọi, nhấn thông báo trên cùng để mở tiến trình. Thông báo gọi số khi chạy nền cần cấu hình push riêng. Nhắc thuốc Android sử dụng lịch cục bộ, hoạt động độc lập với push.

## Phạm vi backend chưa hỗ trợ

- **Hủy và đổi lịch khám** dành cho nhân viên. Bệnh nhân có thể xem trước biểu mẫu trên app.
- **Thanh toán trực tuyến** chưa mở cho tài khoản `PATIENT`. Màn hình thanh toán đang ở chế độ xem trước.
- **Thống kê hàng đợi** chưa có số thứ tự đang phục vụ, số người phía trước, thời gian chờ và tỷ lệ tiến độ.
- **Hướng dẫn chuẩn bị trước khám** chưa có trong dữ liệu chi tiết lịch hẹn.

## Cấu trúc repo

```text
lib/main.dart   Điểm khởi chạy ứng dụng
lib/app/        Giao diện chung, điều hướng và khởi tạo dependencies
lib/core/       Cấu hình API, HTTP client, lưu phiên và widget dùng chung
lib/features/   Mô hình, repository, ViewModel và màn hình theo tính năng
android/        Cấu hình build Android
ios/            Cấu hình build iOS
assets/         Hình ảnh thương hiệu và font
test/           Kiểm thử Flutter
```

## Cấu hình và chạy trên máy ảo Android (Windows)

1. **Chuẩn bị môi trường**

   **a. Tải và cài Flutter SDK**

   - Tải file `flutter_windows_3.47.8-stable.zip` cho **Windows x64**. Bản Flutter **3.47.8** đã kèm Dart **3.13.7**. [Tải file ZIP](https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.47.8-stable.zip) · [Kho phiên bản Flutter](https://docs.flutter.dev/install/archive?tab=windows)
   - Giải nén vào thư mục có quyền ghi, ví dụ `C:\src`, để có thư mục `C:\src\flutter`. Mở **Start**, tìm **Edit environment variables for your account**, rồi chọn **Path > Edit > New** và thêm `C:\src\flutter\bin`. Nếu giải nén ở chỗ khác, dùng đường dẫn `flutter\bin` tương ứng. [Cách thêm Flutter vào Path](https://docs.flutter.dev/install/add-to-path#windows)
   - Mở lại PowerShell và chạy `flutter --version`. Kết quả cần hiện Flutter **3.47.8** và Dart **3.13.7**.

   **b. Tải và cài Android Studio**

   Chọn **Android Studio bản Stable cho Windows 64-bit**, file cài đặt **`.exe`**. Chạy file, mở Android Studio và hoàn tất **Setup Wizard** để cài các gói mặc định. [Tải Android Studio](https://developer.android.com/studio) · [Hướng dẫn cài trên Windows](https://developer.android.com/studio/install#windows)

   **c. Chọn các gói trong SDK Manager**

   Từ màn hình chào của Android Studio, mở **More Actions > SDK Manager**. Nếu đang mở một project, vào **Tools > SDK Manager**.

   | Tab | Gói cần cài |
   | --- | --- |
   | **SDK Platforms** | **Android SDK Platform 36** trong nhóm **Android 16.0 (Baklava)**. Bật **Show Package Details** để chọn đúng dòng **API 36.0**. |
   | **SDK Tools** | **Android SDK Platform-Tools**, **Android SDK Command-line Tools (latest)**, **Android Emulator** và **CMake**. |
   | **SDK Tools** khi bật **Show Package Details** | Mở rộng **Android SDK Build-Tools** và chọn **36.0.0**. Mở rộng **NDK (Side by side)** và chọn **28.2.13676358**. |

   Bấm **Apply > OK** để tải và cài các gói. Nếu máy ảo báo lỗi tăng tốc phần cứng, kiểm tra **Virtualization** trong **Task Manager > Performance > CPU** và cấu hình **Windows Hypervisor Platform** theo hướng dẫn. [Thiết lập Android cho Flutter](https://docs.flutter.dev/platform-integration/android/setup) · [Tăng tốc máy ảo trên Windows](https://developer.android.com/studio/run/emulator-acceleration#vm-windows)

   <details>
   <summary>Ảnh minh họa SDK Platforms và SDK Tools</summary>

   ![Tab SDK Platforms với Android SDK Platform 36 được chọn](https://cordova.apache.org/static/img/blog/2026/cordova-android-16-platform-sdk-36.png)

   ![Tab SDK Tools với Show Package Details được bật và Build-Tools 36.0.0 được chọn](https://cordova.apache.org/static/img/blog/2026/cordova-android-16-sdk-build-tools-3600.png)

   Ảnh chụp trên macOS minh họa vị trí các tab và gói cần chọn trong SDK Manager. [Nguồn ảnh Apache Cordova](https://cordova.apache.org/announcements/2026/03/06/cordova-android-15.0.0.html)

   </details>

2. **Tải dependencies.** Mở PowerShell tại thư mục repo chứa `pubspec.yaml`.

   ```powershell
   flutter doctor --android-licenses
   flutter doctor -v
   flutter pub get
   ```

3. **Mở máy ảo.** Trong **Tools > Device Manager**, tạo máy ảo loại **Phone** với system image **API 36** (`x86_64` cho máy Intel/AMD). Mở máy ảo, chờ vào màn hình chính rồi chạy `flutter devices` để lấy ID, ví dụ `emulator-5554`.

4. **Khởi động backend khi cần đăng nhập.** Chạy backend Docker theo [README nhánh `mvp`](https://github.com/trungng29/DATN_maternal_healthcare_support_system/blob/mvp/README.md), chuẩn bị tài khoản `PATIENT` và kiểm tra gateway từ máy tính.

   ```powershell
   Invoke-RestMethod http://localhost:8080/health
   ```

5. **Chạy app.** Thay `emulator-5554` bằng ID từ `flutter devices` nếu khác.

   ```powershell
   flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8080 --dart-define=WEB_BASE_URL=http://10.0.2.2:3000
   ```

   `10.0.2.2` trỏ đến `localhost` của máy chạy Android Emulator. `API_BASE_URL` dùng URL gốc của gateway, gồm scheme, host và port. Chạy lại `flutter run` sau khi đổi URL. [Mạng của Android Emulator](https://developer.android.com/studio/run/emulator-networking-address)

   Thẻ **Cẩm nang thai kỳ** mở đường dẫn công khai `/cam-nang-thai-ky` trong trình duyệt ngoài. Bản debug mặc định dùng cổng 3000 trên `10.0.2.2` ở Android hoặc `localhost` ở iOS Simulator. Khi phát hành, truyền `--dart-define=WEB_BASE_URL=https://<tên-miền-web>` với địa chỉ web thực tế, không kèm đường dẫn, tham số hay token. Nếu thiếu địa chỉ HTTPS hợp lệ, ứng dụng báo chưa cấu hình và không mở liên kết.

App mở được màn hình đăng nhập khi backend chưa chạy. Chỉ cần cấu hình Firebase khi thử push qua FCM. [Hướng dẫn cấu hình push](docs/PUSH_NOTIFICATION_SETUP.md)
