# An Tâm Medical · Patient mobile prototype

Flutter app cho Android và iOS, triển khai từ bộ thiết kế `Mobile-prototype.zip`. Tên project/package vẫn là `maternal_health_care`, organization `ptit.mhc`.

## Chạy thử

```sh
flutter pub get
flutter devices
flutter run -d <device-id>
```

Trên Windows, tạo và khởi động Android Virtual Device trong Android Studio > Device Manager trước khi chạy. Để chạy iPhone Simulator hoặc build iOS, dùng máy Mac có Xcode.

Máy này đã có AVD `medium_phone`. Có thể mở bằng `flutter emulators --launch medium_phone`, sau đó chạy `flutter run -d emulator-5554` (kiểm tra ID thực tế qua `flutter devices`).

Màn hình đầu tiên là đăng nhập demo. Nhập bất kỳ email/số điện thoại và mật khẩu từ 4 ký tự. Không có xác thực thật.

## Màn hình

- Năm tab: Tổng quan, Lịch khám, Hàng đợi, Hóa đơn, Cá nhân.
- Luồng phụ: chi tiết lịch, đổi/hủy lịch demo, chi tiết hóa đơn, thanh toán demo, kết quả, chỉnh sửa hồ sơ, thông báo.
- Các mục chưa triển khai được được ẩn khỏi giao diện. Quên mật khẩu và Đăng ký có luồng biểu mẫu mô phỏng.

Toàn bộ dữ liệu chỉ lưu trong bộ nhớ, sẽ đặt lại khi tắt app. Thanh toán không gửi dữ liệu ra ngoài và không tạo giao dịch thật. Hàng đợi là dữ liệu minh họa chỉ đọc.

## Kiểm tra

```sh
flutter analyze
flutter test
flutter build apk --debug
```

Font Be Vietnam Pro được đóng gói trong `assets/fonts` với giấy phép ở `assets/fonts/OFL.txt`. Biểu tượng app có thể tạo lại bằng `tool/generate_app_icons.ps1` trên Windows. Các vấn đề và giới hạn được ghi trong `IMPLEMENTATION_LOG.md`.

Ảnh chụp từ máy ảo Android nằm trong `docs/previews`.
