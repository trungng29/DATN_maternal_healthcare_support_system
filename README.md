# Tâm An Hospital · Patient mobile

App Flutter Android/iOS kết nối NestJS qua Kong gateway, đối chiếu source backend ngày 29/11/2026. Package: `maternal_health_care`, organization: `ptit.mhc`. Source được tổ chức theo feature-first MVVM; các file root cũ chỉ export tương thích.

## Trạng thái triển khai ngày 29/11/2026

- Giữ UI, năm tab, các component và luồng auth/profile/appointments/queue đã hoạt động.
- Tab Lịch khám có hai sub-tab **Lịch của tôi / Đặt lịch khám**. Booking theo website: dịch vụ → bác sĩ/ngày/giờ → hồ sơ/xác nhận → phiếu hẹn; giá từ backend và request idempotent.
- Trong **Lịch của tôi**, chọn **Danh sách / Thời khóa biểu**. Lịch tuần có cột giờ, chuyển tuần, Hôm nay/Lịch gần nhất, số lịch mỗi ngày và chạm lịch để mở chi tiết. Vuốt ngang xem các ngày, cuộn dọc xem giờ. Danh sách vẫn là mặc định; bộ lọc dùng chung và lịch tuần tải đủ các trang riêng.
- Màu, logo gốc, slogan và icon app đồng bộ website TÂM AN HOSPITAL. Chạy `powershell -File tool/sync_website_brand.ps1` để cập nhật từ repo website; xem [báo cáo booking và branding](docs/BOOKING_AND_WEBSITE_BRAND.md).
- Quy định màu bắt buộc trong [AGENTS.md](AGENTS.md): không dùng hồng/đỏ, kể cả error/loading/refresh. Mobile dùng xanh cho các trạng thái này; script đồng bộ không nhập token danger của website và từ chối palette vi phạm. Kiểm tra bằng `flutter test test/color_policy_test.dart`.
- Đã nối Billing PATIENT list/detail/summary và Notification inbox/unread/read-all/read-one thực sự từ backend hiện tại; thay preview bằng dữ liệu thật ở hai nhóm này.
- Tổng quan/Cá nhân hiển thị avatar server qua GET private `/api/patients/me/avatar`, cùng nguồn với website. Ảnh tự đối soát khi mở tab/resume và mỗi 15 giây khi trang đang hiển thị; chưa có ảnh thì dùng chữ viết tắt. Chưa thêm UI upload/xóa ảnh trên mobile.
- Push Android/iOS có client gateway, ViewModel token lifecycle và backend device API/worker FCM/migration. **Chưa bật gửi thật:** người dùng chưa có Firebase project, config app, ADC và APNs. Mặc định `PUSH_ENABLED=false` để app tiếp tục chạy bình thường.
- Checkout và hủy/đổi lịch vẫn staff-only: giữ component preview và khóa xác nhận. Không mở quyền backend nghiệp vụ để lách giới hạn.
- Tự cập nhật khi app mở: SSE inbox báo thay đổi, refresh khi chuyển tab/quay lại/resume; kiểm tra dự phòng mỗi 15 giây trên route hiện tại. Giữ dữ liệu/filter/phân trang trong lúc tải, dừng khi xuống nền. Không cần Firebase cho cơ chế này.
- Kết quả test/build và giới hạn kiểm chứng xem báo cáo bên dưới; không coi automated fake-gateway tests là gửi push thật.

| Tài liệu | Nội dung |
|---|---|
| [Kiến trúc](docs/ARCHITECTURE_REFACTOR_REPORT.md) | Cấu trúc MVVM, DI và quyết định giữ tương thích |
| [API](docs/API_INTEGRATION_REPORT.md) | Inventory method/path đầy đủ và trạng thái nối |
| [Màn hình thiếu](docs/MISSING_FRONTEND_SCREENS.md) | Thiết kế cần bổ sung, API liên quan và ưu tiên |
| [Push setup](docs/PUSH_NOTIFICATION_SETUP.md) | Tạo Firebase, cấu hình Android/iOS/server, migration và test matrix |
| [Kiểm chứng](docs/IMPLEMENTATION_VERIFICATION_REPORT.md) | Kết quả thực tế và những phần chưa xác nhận |

## Chạy với Docker local

Khởi động backend ở repo server trước. Gateway mặc định công bố port **8080**. Kiểm tra từ máy tính:

```powershell
Invoke-RestMethod http://localhost:8080/health
```

Health này chỉ xác nhận Auth/gateway đáp ứng; chưa xác nhận Patient, Appointment hoặc Queue hoạt động.

```sh
flutter pub get
flutter devices
flutter run -d <android-emulator-id> --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

Build debug trên Android mặc định dùng `http://10.0.2.2:8080` nếu không truyền URL. Nếu cần mở máy ảo trên máy Windows này:

```sh
flutter emulators --launch medium_phone
```

Điện thoại Android thật cần cùng mạng với máy chạy Docker và firewall cho phép TCP 8080. Dùng IPv4 Wi-Fi/Ethernet của máy host, không dùng IP container:

```sh
flutter run -d <phone-id> --dart-define=API_BASE_URL=http://192.168.1.20:8080
```

iOS Simulator trên Mac dùng `--dart-define=API_BASE_URL=http://localhost:8080` nếu Docker cũng chạy trên Mac đó. Nếu Docker ở máy khác, dùng IP LAN máy chạy Docker. Build iOS cần macOS/Xcode.

`API_BASE_URL` chỉ chứa scheme + host + port, **không thêm `/api`** hoặc đường dẫn khác. Ví dụ đúng: `http://10.0.2.2:8080`. Auth gọi `/auth/*`, các domain dùng `/api/patients`, `/api/appointment`, `/api/queue`. Thay URL cần chạy lại app; hot reload không cập nhật dart-define.

Đăng nhập bằng **email và mật khẩu của tài khoản PATIENT thực sự tồn tại trong database**. App không còn chấp nhận thông tin bất kỳ. Xem seed hiện hành của backend để lấy tài khoản phát triển; tài khoản demo trong README backend có thể không có trong database. Có thể đăng ký tài khoản mới ngay trong app; thao tác này tạo tài khoản thật, sau đó cần hoàn thiện hồ sơ.

## Chức năng đã nối API

- Đăng nhập, đăng ký, kiểm tra tài khoản hiện tại, khôi phục phiên, refresh token xoay, đăng xuất. Chỉ role `PATIENT` được vào app.
- Token lưu trong secure storage thành một cặp, theo từng API origin; dữ liệu hồ sơ/lịch khám chỉ giữ trong bộ nhớ. Nhiều request hết hạn cùng lúc dùng chung một lần refresh; retry tối đa một lần. 403 không kích hoạt refresh.
- Quên mật khẩu gửi yêu cầu thật; nhận 202 không chứng minh email đã được gửi. SMTP/reset URL phải được cấu hình ở backend. Luồng mở deep link/reset token native chưa triển khai.
- Đọc/tạo/cập nhật hồ sơ của tôi. Hồ sơ chưa tồn tại mở form hoàn thiện. PUT dùng đúng DTO và version; xung đột yêu cầu tải lại rõ ràng, không tự ghi đè nội dung đang sửa. Số điện thoại nhận `0...` hoặc `+84...`; ngày sinh giữ dạng ngày, không đổi timezone.
- Lịch khám: danh sách, bộ lọc đầy đủ trạng thái backend, cursor pagination, tải lại chi tiết. Trang chủ truy vấn lịch sắp tới riêng để không bị ảnh hưởng bởi trang lịch sử/bộ lọc. Tên bác sĩ lấy bổ sung từ Doctor; thiếu thông tin không dùng tên mẫu.
- Hành trình/vé khám của chính bệnh nhân. Parse protobuf Timestamp và version string; chỉ coi 404 `ACTIVE_JOURNEY_NOT_FOUND` là chưa có lượt khám. Tự cập nhật qua SSE inbox và polling 15 giây khi Tổng quan/Hàng đợi hiển thị; chi tiết có cơ chế refresh riêng, dừng khi xuống nền. Push FCM vẫn cần cấu hình riêng.
- Loading, empty, error và nút thử lại theo từng nhóm dữ liệu; xóa bộ nhớ và mọi route riêng tư khi đăng xuất/hết phiên.

## Phạm vi backend chưa hỗ trợ

- Giữ đủ năm tab và các component cũ: hóa đơn/chi tiết/thanh toán/kết quả, nút và form hủy/đổi lịch, thông báo, thống kê/timeline hàng đợi và menu cá nhân. Phần chưa có API/quyền PATIENT có nhãn xem trước hoặc giá trị “—”; không xóa component vì thiếu backend.
- PATIENT chưa được hủy/đổi lịch: giữ form nháp và khóa xác nhận; liên hệ phòng khám để thực hiện yêu cầu.
- Hóa đơn list/detail và inbox thông báo đã dùng API PATIENT thật. Chỉ thanh toán/checkout còn preview; không gọi API nhân viên hoặc ghi nhận giao dịch. Trạng thái đọc thông báo và unread badge được đồng bộ từ backend.
- Self Queue chưa trả số đang phục vụ, số người phía trước, thời gian chờ thực tế hoặc phần trăm tiến độ. Giữ các vùng hiển thị với “—” và thanh trung tính; số của bệnh nhân lấy từ ordinal nếu có. Vé/phòng/trạng thái và timeline chỉ dùng dữ liệu được server trả.
- Đặt lịch mới qua slot hold là luồng bổ sung về sau; chưa có màn hình tạo lịch ở bản này.

Bảng component lịch sử nằm trong [IMPLEMENTATION_LOG.md](IMPLEMENTATION_LOG.md); trạng thái mới nhất và inventory đầy đủ xem các báo cáo ngày 29/11/2026 phía trên.

## Cấu trúc

```text
lib/api/api_client.dart     URL, transport, lỗi, secure storage, session/refresh
lib/api/repositories.dart   Auth/Patient/Appointment/Queue và adapter response
lib/models.dart             Model theo contract và parser ngày/giờ
lib/app_data.dart           ChangeNotifier, trạng thái dữ liệu và vòng đời phiên
lib/main.dart               Bootstrap, login, navigation và polling lifecycle
lib/auth_screens.dart       Đăng ký/quên mật khẩu
lib/tab_screens.dart        Tổng quan, lịch khám, hàng đợi, cá nhân
lib/flow_screens.dart       Chi tiết lịch, tạo/chỉnh sửa hồ sơ
lib/placeholder_screens.dart Hóa đơn/thanh toán/thông báo và form hủy/đổi chờ backend
lib/queue_widgets.dart      Card thống kê, timeline, hướng dẫn và hoàn thiện hồ sơ
```

Không có một response envelope chung cho backend: mỗi repository parse đúng domain; không generate client từ OpenAPI cũ còn lệch implementation. Không đưa `.env`, private key hoặc database credentials của backend vào app.

## Android, iOS và production

Android có INTERNET permission ở main manifest; HTTP cleartext chỉ bật ở debug manifest. Tắt Android backup để tránh khôi phục dữ liệu secure storage mà mất khóa thiết bị.

iOS Debug dùng `Runner/Info-Debug.plist` cho HTTP local; Profile/Release giữ ATS mặc định. Runner có cấu hình Keychain entitlements cho secure storage. Các cấu hình iOS cần xác nhận bằng Xcode trên Mac.

Release yêu cầu truyền origin HTTPS hợp lệ; thiếu URL hoặc dùng HTTP sẽ hiển thị lỗi cấu hình khi mở app:

```sh
flutter build appbundle --release --dart-define=API_BASE_URL=https://api.tenmiencuaban.com
```

Trước phát hành Google Play/App Store, cấu hình ký app riêng. Android hiện vẫn giữ signing debug từ template dự án; lệnh build release không thay thế bước ký để phát hành.

## Kiểm tra

```sh
flutter analyze
flutter test
flutter build apk --debug
```

Kiểm thử dùng HTTP adapter giả và storage trong bộ nhớ; không đăng ký tài khoản hay sửa database server. Chúng kiểm tra token rotation/concurrency, phiên hết hạn, DTO hồ sơ, parsing Queue, pagination, onboarding, route riêng tư và giao diện 320px. Để xác nhận toàn bộ với server thật, cần tài khoản PATIENT, lịch khám và journey thử nghiệm đã được backend chuẩn bị.

APK debug: `build/app/outputs/flutter-apk/app-debug.apk`. Font Be Vietnam Pro được đóng gói trong `assets/fonts`, giấy phép tại `assets/fonts/OFL.txt`. Lịch sử prototype và các kiểm tra cũ ở `IMPLEMENTATION_LOG.md`.
