# Tâm An Hospital · Ứng dụng bệnh nhân

Ứng dụng Flutter cho Android và iOS, kết nối backend NestJS qua Kong Gateway. Bệnh nhân có thể quản lý hồ sơ, đặt và xem lịch khám, theo dõi lượt khám, xem hóa đơn và đọc thông báo.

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
   flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8080
   ```

   `10.0.2.2` trỏ đến `localhost` của máy chạy Android Emulator. `API_BASE_URL` dùng URL gốc của gateway, gồm scheme, host và port. Chạy lại `flutter run` sau khi đổi URL. [Mạng của Android Emulator](https://developer.android.com/studio/run/emulator-networking-address)

App mở được màn hình đăng nhập khi backend chưa chạy. Chỉ cần cấu hình Firebase khi thử push qua FCM. [Hướng dẫn cấu hình push](docs/PUSH_NOTIFICATION_SETUP.md)
