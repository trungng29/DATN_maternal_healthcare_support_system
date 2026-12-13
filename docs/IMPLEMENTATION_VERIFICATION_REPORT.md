# Báo cáo kiểm chứng triển khai · 29/11/2026

## Đợt hiển thị avatar website/server

**85/85 tests đạt**, analyzer sạch. Bảy tests mới dùng WebP nhị phân, đúng API private của website, kiểm tra Bearer/401 retry, JSON error envelope trên response bytes, 404/403/503, ảnh không đổi/đổi/xóa, giữ ảnh khi lỗi mà hồ sơ vẫn tải, logout/đổi tài khoản với response cũ, corrupt-image fallback/recovery và tự cập nhật cùng ảnh giữa Tổng quan/Cá nhân.

Không thêm upload/delete UI hoặc thay backend/website. Ảnh chỉ trong bộ nhớ; bytes bị xóa theo phiên, widget evict memory cache khi thay/dispose. Các kết quả bên dưới là lịch sử; chưa tính lại coverage cho đợt avatar. Log kiểm tra local tại `build/avatar-{tests,suite,analyze}.log`.

Build debug split-per-ABI thành công (`build/avatar-build.log`); cài đè APK x86_64 trên AVD `emulator-5554`, giữ phiên/dữ liệu. Screenshot thực xác nhận Tổng quan/Cá nhân hiển thị cùng ảnh đang lưu trên server; log theo PID không có Flutter/plugin/fatal exception. Không upload/xóa ảnh thật hoặc sửa tài khoản; thử đổi/xóa/đổi phiên dùng adapter fixture. Native UI hierarchy dump không ổn định ở lần kiểm tra này, nên xác nhận hai màn bằng screenshot trực tiếp và tọa độ điều hướng đã quan sát. Artifact `build/avatar-native-{home,profile}.png`, `build/avatar-native.log` chỉ lưu local. Chưa build iOS trên Windows.

## Đợt thêm thời khóa biểu trong Lịch của tôi

**78/78 tests đạt**, analyzer sạch, format đạt; build debug split-per-ABI thành công. Thêm 10 tests về tuần UTC+7/cuối năm, from/to/owner/status và pagination, lỗi trang sau, stale response, refresh nền lỗi rồi hồi phục, đổi filter khi ẩn, phân làn đúng thời lượng, lịch/chi tiết ở 320px, chữ 140% và chuyển tuần/Hôm nay, tự cập nhật/dừng khi đổi chế độ. Bộ test booking/list/placeholder/session và rule màu tiếp tục đạt. Chưa tính lại coverage cho đợt này.

Native QA trên `emulator-5554`: cài đè giữ phiên/dữ liệu, đọc lịch hẹn có sẵn từ backend local, chuyển Danh sách → Thời khóa biểu, chuyển tuần/chọn ngày, mở chi tiết thật từ thẻ và quay lại. Không thấy Flutter/plugin/fatal exception theo PID. Không tạo/sửa/hủy lịch hoặc dữ liệu server. Không thay website/backend; API list hiện có đủ hỗ trợ from/to/status/cursor. iOS chưa build trên Windows. Artifact trong `build/timetable-*` là local, gồm screenshot/log thực và ảnh widget với fixture riêng. Kết quả các đợt bên dưới là lịch sử.

## Đợt khóa màu hồng/đỏ và sửa loading refresh

**68/68 tests đạt**, analyzer sạch. Ba regression tests mới kiểm tra màu source/native, theme đã resolve và pixel pull-to-refresh ở cả lúc đang kéo lẫn lúc callback refresh còn chờ. Các role fixed sinh hồng tím đã được thay bằng palette khai báo rõ; error/attention dùng xanh. Mọi refresh dùng chung `AppRefreshIndicator` xanh trên trắng. Rule nằm trong `AGENTS.md`.

Script sync website không nhập danger; đã thử token đầu vào vi phạm trong fixture local và xác nhận script từ chối trước khi ghi palette/manifest/logo. Các số test/coverage bên dưới là lịch sử của từng đợt; chưa tính lại coverage cho thay đổi màu này.

Build debug split-per-ABI thành công, APK x86_64 đã cài đè và cold-start trên `emulator-5554`, không xóa phiên/dữ liệu. Log theo PID không có Flutter/plugin/fatal exception. Tại lần kiểm tra này `localhost:8080/health` timeout; app hiển thị lỗi kết nối bằng palette xanh nên chưa xác minh native refresh với dữ liệu thật. Không coi widget pixel test là kiểm tra live API. Screenshot/log local tại `build/color-policy-current.png`, `build/color-policy-native.log`; kết quả suite/analyze/build tại `build/color-policy-*.log`. Website/backend và dữ liệu server không bị thay đổi.

## Đợt đặt lịch và đồng bộ nhận diện website

Đã thêm sub-tab **Lịch của tôi / Đặt lịch khám** theo quy trình `PatientBookingPage.tsx` của website. Booking gồm chọn dịch vụ/chuyên khoa, bác sĩ hoặc bệnh viện sắp xếp, ngày/giờ, hồ sơ và xác nhận, phiếu hẹn. UI chia 6 dịch vụ/trang và cố định CTA bước 1 để phù hợp điện thoại; các tab/component/luồng đang có tiếp tục hoạt động. Chi phí đọc từ API estimate và hold/create dùng stable Idempotency-Key qua refresh/retry. Xem mapping chi tiết, payload, giới hạn và cách sync tại `BOOKING_AND_WEBSITE_BRAND.md`.

Nhận diện mobile dùng đúng logo website, wordmark/slogan TÂM AN HOSPITAL, token CSS và font Be Vietnam Pro. `tool/sync_website_brand.ps1` sinh palette Dart, copy nguyên logo có kiểm tra hash và tạo launcher icons Android/iOS. Tên hiển thị và foreground notification title đã đổi. Nền cảnh báo tiếp tục xanh nhạt theo yêu cầu trước. Source website và backend không bị thay đổi trong đợt này.

Kết quả mới nhất: **65/65 Flutter tests đạt**, analyzer sạch; format đạt, line coverage **3165/3756 = 84,27%**. 16 tests mới gồm lựa chọn/quote/ngày UTC+7/DTO, hồ sơ thiếu, timeout/hết chỗ, idempotency/network/401, double-submit, eligibility/release, stale response, quote lỗi, pagination/draft và luồng đầy đủ ở màn hình 320px. Các số 49/39 tests trong các mục trước là lịch sử.

`flutter build apk --debug --split-per-abi` và `flutter build apk --release --dart-define=API_BASE_URL=https://example.invalid` đều thành công; release khoảng 54,9 MB và chỉ dùng để kiểm tra compile/R8 với debug signing sẵn có. Không dùng origin ví dụ hoặc artifact đó để phát hành.

Đã cài đè APK debug x86_64 mới lên AVD `medium_phone`, giữ dữ liệu/phiên hiện có. App khởi động thành công với nhận diện mới; đọc danh mục thật qua Docker gateway. Native QA chỉ đi qua phần chọn dịch vụ/thời gian, không xác nhận tạo lịch bằng tài khoản đang lưu. Hold/create/release được xác nhận trong test bằng HTTP adapter giả; chưa coi là live booking end-to-end. iOS chưa build trên Windows. Không có credential Firebase/APNs mới hoặc push provider test thật.

Native QA nhận 200 từ doctor theo chuyên khoa, bookable-slots và estimate. UI hiển thị giờ trống buổi sáng/chiều và giá dự kiến từ server; log xác nhận availability tự revalidate khoảng 15 giây khi đang ở bước 2. Ảnh local: `build/booking-brand-services.png`, `build/booking-brand-time.png`; `build/booking-price-ui.xml` xác nhận bảng chi phí đã render. ColorScheme Material được gán các surface/container từ palette website để chip/dialog không dùng nền tím/hồng mặc định. XML/plist và kích thước/opacity launcher icons hợp lệ; hash logo gốc khớp; `git diff --check` đạt. Không có Flutter/plugin/fatal exception trong log theo PID kiểm tra.

## Đợt sửa tự động cập nhật dữ liệu

Trạng thái mới nhất: **49/49 Flutter tests đạt**, analyzer sạch, format đạt; line coverage **2409/2932 = 82,16%**. Các số 39 tests trong mục kiểm thử trước là lịch sử. Không sửa backend hoặc chạy lại toàn bộ backend tests trong đợt này.

Đã nối SSE inbox có sẵn bằng `LiveUpdatesRepository` / `LiveUpdatesViewModel`, dùng chung auth/refresh và cancellation. Header `Accept: text/event-stream`; timeout nhận dành cho stream không bị giới hạn 15 giây của REST; heartbeat quá 45 giây không đến thì reconnect. Reconnect backoff 2/5/10/20/30 giây, event burst debounce 250 ms, resync sau mở/kết nối lại. Đóng stream trước cleanup session; late response vẫn bị session revision guard loại bỏ.

`AutoRefresh` dùng RouteObserver và app lifecycle: refresh khi chuyển tab, quay lại route/resume, nhận SSE/push invalidation; polling 15 giây dự phòng trên route đang hiển thị. Các tab, chi tiết lịch khám/hóa đơn và inbox đều áp dụng. Route bị che và app xuống nền ngừng polling; form chỉnh sửa giữ draft. ViewModel background refresh không xóa list, giữ các trang/filter/cursor và dữ liệu cũ khi lỗi; request không chồng nhau. SSE không thay thế push background/terminated và không yêu cầu Firebase.

Mười tests mới trong `auto_refresh_test.dart` xác nhận parser fragmented/CRLF/heartbeat, auth refresh cho stream, debounce/reconnect/cancellation, timer/lifecycle/route awareness, event trong lúc request đang chạy, bảo toàn list phân trang/bộ lọc và thay đổi UI Lịch khám không vuốt refresh. Chạy toàn bộ suite bằng `flutter test --coverage`.

`flutter build apk --debug --split-per-abi` thành công; các artifact tại `build/app/outputs/flutter-apk/app-{armeabi-v7a,arm64-v8a,x86_64}-debug.apk`. Đã cài đè bản x86_64 mới lên **AVD medium_phone hiện có**, giữ dữ liệu/phiên; cách chia APK theo ABI vượt qua lỗi thiếu dung lượng mà không cần clear/uninstall app. App khởi động thành công, log theo PID không có E/flutter/plugin/fatal exception.

Trong đợt này Docker backend đã chạy và gateway health trả 200. Log gateway xác nhận app đọc profile, appointment, Billing, inbox bằng phiên hiện có; Queue trả known-empty 404. Profile tự được đọc lại ở các mốc 13:43:27 và 13:43:42 ngày 29/11/2026 (Asia/Saigon) mà không vuốt; khi đưa app xuống nền, GET SSE đóng với HTTP 200. Không tạo/sửa dữ liệu để ép event, nên chưa xác nhận end-to-end một thay đổi nghiệp vụ từ portal qua RabbitMQ tới app. Test fake SSE không được coi là kiểm chứng broker/live mutation. iOS và FCM/APNs vẫn chưa được kiểm tra qua thiết bị/provider thật. Các dòng runtime không có backend ở phần triển khai cũ phía dưới là lịch sử của lần trước.

Đã đưa app về foreground sau thời gian xuống nền: profile/SSE ban đầu nhận 401 do access token hết hạn, client refresh phiên rồi profile trả lại 200 mà không cần vuốt hay đăng nhập lại. Không đọc/xuất token ra log. Để app tiếp tục mở trên emulator sau kiểm tra.

## Đợt kiểm thử lại theo yêu cầu

Kiểm tra source Flutter, chạy lại toàn bộ bộ test Flutter và Notification backend, rà race condition của phiên/push, cấu hình native và build Android. Giữ các thay đổi chưa commit của hai repo. Không kiểm thử toàn bộ backend/web portal ngoài phạm vi mobile và Notification trong đợt này.

**Phát hiện và sửa 7 lỗi**, mỗi lỗi có test tái hiện thất bại trước sửa rồi đạt sau sửa:

| Tình huống | Trước sửa | Sau sửa / test |
|---|---|---|
| Login trả chậm sau logout | Token cũ được lưu lại | Chặn acceptSession khi session revision đã đổi; `session_regression_test.dart` |
| `/auth/me` trả chậm sau chuyển account | Response A có thể xóa session B | Loại response authenticated của revision cũ, gồm lần retry; `session_regression_test.dart` |
| Cleanup đang chờ device/native | Xóa nhầm session mới | Invalidate trước await, chỉ clear đúng revision; tách refresh giữa các phiên; `session_regression_test.dart` |
| Inbox trả sau reset | Query unread-count bằng phiên tiếp theo | Kiểm revision/request trước query kế tiếp; `session_regression_test.dart` |
| Thu hồi permission trong Settings | Resume vẫn ready | Kiểm permission mỗi activate/resume và phục hồi khi cấp lại; `notifications_test.dart` |
| Payload thiếu binding, registration chưa xong | Null binding khớp null local | Yêu cầu ready + binding khác null + đúng account/binding; `notifications_test.dart` |
| Hiển thị local notification đang chờ khi logout | Notification xuất hiện sau clear | Serialize foreground show cùng cleanup; `notifications_test.dart` |

Kết quả mới nhất: **39 Flutter tests đạt**, `flutter analyze` sạch, format không có thay đổi. `flutter test --coverage`: **2143/2698 dòng = 79,43%**; artifact `coverage/lcov.info` bị Git bỏ qua. Đây là line coverage của source Dart được đo, không chứng minh native Firebase/APNs hoặc mọi nhánh runtime đã được kiểm thử.

Backend có thêm `mobile-push.integration.spec.ts` và runner `services/scripts/run-notification-push-integration.cjs`. Runner tạo PostgreSQL tạm trên port trống với credentials test ngẫu nhiên, chỉ migrate DB `codex_mobile_push_test`, rồi chạy bộ test Notification. **40 tests đạt, 6 skipped; 9 suites đạt, 3 skipped.** Sáu tests mới dùng Prisma/SQL thật để kiểm tra concurrent/idempotent registration, ownership/rebind, token unique, stale job suppression, `FOR UPDATE SKIP LOCKED` giữa hai worker, invalid-token và persisted retry. Firebase Admin send được fake; 6 tests SMTP/SSE cũ vẫn skip do thiếu hạ tầng tương ứng. Server DB không bị migrate hoặc seed; PostgreSQL tạm được dừng và thư mục tạm được dọn sau test.

Chạy lại bằng:

```sh
# Repo mobile
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test --coverage
flutter build apk --debug
flutter build apk --release --dart-define=API_BASE_URL=https://example.invalid

# Repo server, thư mục services
node scripts/run-notification-push-integration.cjs
npx nest build notification-service
```

`https://example.invalid` chỉ phục vụ kiểm tra compile/release, không phải backend deploy; không dùng artifact đó để phát hành. Release vẫn dùng debug signing theo cấu hình sẵn có. iOS và push qua provider thật tiếp tục chưa được kiểm chứng vì Windows và chưa có Firebase/APNs.

Đã tạo AVD riêng `codex_mhc_retest_20261129` bằng system image Android 36 Google Play x86_64; không sửa/xóa AVD `medium_phone` của người dùng. Cài thành công **cả APK debug và release cuối cùng**, cold-start đều trả `Status: ok` và hiển thị màn hình đăng nhập. Bấm Đăng nhập với form trống hiển thị đúng lỗi email/mật khẩu, không tạo request đăng nhập. Log theo PID không thấy `E/flutter`, `MissingPluginException`, `PlatformException` hoặc fatal crash. Có cảnh báo Firebase chưa có native config đúng với tình trạng hiện tại, không làm app crash khi push tắt. Artifact: `build/retest-login.png`, `build/retest-validation.xml`, `build/retest-release-login.png`, các log `build/retest-*-build.log` / `build/retest-*-runtime-check.log`. AVD tạm được tắt và xóa sau kiểm tra; không có Firebase/APNs/provider delivery thật trong smoke test này.

## Công việc đã thực hiện

- Audit frontend hiện có, Git working tree hai repo, controller/DTO/service/presenter/Prisma và Kong của backend hiện tại. Giữ thay đổi chưa commit; bản frontend trước sửa lưu ở `build/baseline-20261129`.
- Refactor feature-first MVVM với ChangeNotifier, constructor DI, ViewModel async revision/disposal guards. Các file root cũ là export/alias tương thích. Không redesign màn hình hay bỏ component.
- Giữ 12 endpoint integration cũ, nối thêm 6 endpoint đọc hóa đơn/inbox/read state; tra specialtyName từ response Doctor. Hóa đơn có list/detail/cursor/status/summary, inbox có pagination/unread/read/read-all/navigation. Có pull-to-refresh/loading/empty/error theo UI hiện có.
- Triển khai gateway Firebase/local notifications + PushViewModel cho Android/iOS, permission/token rotation, queue navigation, account/binding filter, foreground dedup và cleanup trước xóa phiên. Không có private key trong Flutter.
- Bổ sung backend tối thiểu: device registration/deactivation, Prisma schema/migration, durable push jobs trong cùng transaction inbox, FCM worker, TTL/retry/ownership checks và tests.
- Giữ checkout/hủy/đổi lịch bị staff-only dưới dạng preview với xác nhận khóa. Màn hình chưa thiết kế được ghi trong báo cáo riêng.

## API coverage

Inventory có **321 method/path riêng biệt theo service**, đã mở rộng alias Nest và thêm Python prediction worker; bao gồm health/nội bộ/nhân viên, không phải 321 API dành cho app bệnh nhân. Có 12 EXISTING_WORKING, 15 INTEGRATED, 4 PARTIALLY_INTEGRATED (2 device routes chờ cấu hình + 2 SSE routes ngoài inbox chưa mở client), 126 MISSING_FRONTEND và 3 BLOCKED_BY_BACKEND; 161 NOT_APPLICABLE. Tám endpoint mới thuộc booking/catalog/doctor/estimate/hold/release. Xem inventory để biết từng dòng và giới hạn mapping gateway. Assistant upstream ngoài repo chưa có source nên không thể kiểm kê path chi tiết.

`INTEGRATED` xác nhận code/client tests, không phải runtime production. Đợt tự động cập nhật đã kiểm tra read-only trên emulator với gateway đang chạy như ghi ở đầu báo cáo; chưa kiểm thử live mutation hoặc production. Không gửi dữ liệu bệnh nhân đến mock service.

## File/module chính đã thay đổi

| Repo | File/module |
|---|---|
| Flutter | `lib/app/{app,di,theme,viewmodels,views}`; `lib/core/{config,network,errors,storage,utils,viewmodels,widgets}` |
| Flutter | `lib/features/{auth,profile,appointments,queue,billing,notifications,home}`; root compatibility exports và `main.dart` |
| Flutter | `pubspec.yaml/lock`, Android Gradle/manifest/notification icon, iOS AppDelegate/plist/entitlements/project |
| Flutter | Tests `api_integration_test.dart`, `widget_test.dart`, `placeholder_test.dart`, `notifications_test.dart`, fixtures `support/fake_api.dart` |
| Flutter | 5 báo cáo yêu cầu, `backend-api-inventory.json`, `tool/audit_backend.py`, README/IMPLEMENTATION_LOG và ghi chú tích hợp |
| NestJS | `services/apps/notification-service/src/push/{mobile-push.controller,mobile-push.service,mobile-push.service.spec,mobile-push.integration.spec}.ts`; runner `services/scripts/run-notification-push-integration.cjs` |
| NestJS | Notification module/service enqueue; cập nhật mock transaction trong notification-events test |
| NestJS | Prisma notification schema + `20261129000000_mobile_push/migration.sql`; package/lock thêm firebase-admin; `.env.example` và Compose thêm env push |

Không reset hoặc commit bất kỳ repo nào. Các thay đổi clinic-manager/doctor/prediction và những thay đổi server đã có trước phiên không thuộc phạm vi refactor mobile.

## Kiểm chứng tự động và build

| Kiểm tra | Kết quả | Giới hạn |
|---|---|---|
| Baseline trước sửa: `flutter test` | 19/19 đạt | HTTP/storage giả trong tests |
| Sau bước tách MVVM, trước integration mới | 19/19 đạt | Xác nhận giữ hành vi của baseline |
| `flutter pub get` | Thành công | Resolve theo SDK Flutter 3.47.8 / Dart 3.13.7 |
| `dart format lib test` | Thành công | Không thay thế runtime |
| `flutter analyze` | Không có vấn đề | Kết quả local Windows |
| `flutter test --coverage` | 65/65 đạt | 49 tests cũ + 16 booking; line coverage 84,27% |
| `flutter build apk --debug` | Thành công | Có Firebase libraries; mặc định PUSH_ENABLED=false vì không có project config |
| `flutter build apk --release --dart-define=API_BASE_URL=https://example.invalid` | Thành công; 54,9 MB | Compile/R8 check, debug signing sẵn có, origin giả chỉ để kiểm thử; không phải artifact phát hành |
| APK debug/release trên AVD riêng | Cài và cold-start thành công, login/validation hiển thị đúng | Android 36 emulator; không xác nhận API live hoặc push thật |
| `npx prisma generate --schema prisma/notification/schema.prisma` | Thành công | Generate client, không migrate DB |
| `npx nest build notification-service` | Thành công | Không deploy/rebuild toàn stack Docker |
| Jest notification-service + PostgreSQL tạm | 40 tests đạt, 6 skipped; 9 suite đạt, 3 skipped | SQL/migration thật trên DB riêng; SMTP/SSE còn skip; FCM fake không gửi thật |
| `git diff --check` / XML & plist parse | Đạt; Compose config hợp lệ | Không thay thế Xcode build/provisioning |
| iOS build | Chưa chạy | Host Windows, không có macOS/Xcode |

APK: `build/app/outputs/flutter-apk/app-debug.apk`. Cảnh báo native access Java, SDK XML tool-version và deprecated API của dependency xuất hiện khi build nhưng không làm build thất bại. Không thêm analyzer suppression để che lỗi.

## Các tình huống có test

- Token rotation single-flight cho request 401 đồng thời; lưu cặp token mới; retry tối đa một lần, 403/login sai không refresh; refresh outage giữ session để thử lại.
- Profile DTO giữ nationalId/version/date-only; account ID khác patient ID; 404 thiếu hồ sơ mở onboarding; 409 giữ draft và yêu cầu reload; số +84 hợp lệ.
- Appointment pagination/cursor/status mới, Queue protobuf timestamp/string version, known empty 404 và invalid route error, response muộn sau logout không khôi phục dữ liệu riêng tư.
- Billing parse integer VND, unknown/pending status, summary duyệt đầy đủ trang; test widget đọc chi tiết và mở payment preview mà không POST Billing.
- Inbox canonical readAt/unread count sau read-all; parse date và nullable; chỉ route resource allowlist/UUID hợp lệ.
- Push permission denied rồi bật lại, đăng ký token theo JWT không gửi accountId trong body, token refresh, foreground dedup, không hiển thị payload khác account/binding, logout remove + clear + bỏ tap cũ, cold-start pending tiêu thụ một lần.
- Chuyển account A → B bỏ payload cũ; logout offline vẫn cố xóa provider token, bỏ token event đến muộn. Logout trong lúc initialize không đăng ký account cũ và lần đăng nhập tiếp vẫn nhận foreground. Device binding 401 không refresh đệ quy làm kẹt cleanup queue.
- Widget private-route expiry, đăng ký/onboarding, profile conflict và bố cục rộng 320px; các form preview hủy/đổi không mutation lịch thật.
- Backend register idempotent, binding thay khi account đổi, token không gắn hai installation, logout theo owner, stale job bị suppress, FCM message chung không PHI và ghi nhận SENT sau provider accept, chặn role/field giả mạo.

## Runtime và thiết bị thực

- `GET http://localhost:8080/health` không kết nối được; `docker ps` không có container đang chạy tại thời điểm kiểm tra. Không tự seed/reset/deploy toàn hệ thống hoặc tạo/sửa dữ liệu bệnh nhân.
- Cài APK mới bằng `adb install -r` và cold-start `ptit.mhc.maternal_health_care/.MainActivity` trên AVD `medium_phone`: khởi động thành công. Giữ dữ liệu/phiên đã có trong emulator; app khôi phục phiên và hiện “Chưa tải được hồ sơ” / lỗi kết nối / nút Thử lại khi backend không chạy. Không xóa dữ liệu, không dùng tài khoản giả để tuyên bố integration thành công. Ảnh `build/mvvm-launch.png` là artifact local bị Git bỏ qua.
- Log khởi động không có `E/flutter`, `MissingPluginException`, `PlatformException` hoặc fatal crash. Có cảnh báo Firebase chưa có default options, đúng với việc chưa cung cấp native config; app vẫn chạy khi PUSH_ENABLED=false. Emulator headless do phiên này tạo được tắt sau kiểm tra.
- Sau smoke test trên, đã sửa thêm guard cho push khi logout trong lúc initialize và build lại APK thành công. Lần cài lại artifact cuối bị `INSTALL_FAILED_INSUFFICIENT_STORAGE` trên AVD (còn khoảng 625 MB). Không xóa dữ liệu app/AVD để ép cài; runtime nêu trên thuộc bản trước chỉnh guard cuối, còn artifact cuối được xác nhận bằng analyzer, 32 tests và build. Cần thêm dung lượng rồi cài lại để xác nhận đúng artifact cuối trên thiết bị.
- Không có Android/iPhone vật lý được kết nối; chưa có Firebase project/FCM/APNs credentials. **Foreground/background/terminated push và permission/token flow chưa được kiểm tra qua provider thật trên thiết bị.** Test fake gateway không thay đổi giới hạn này.
- Migration push mới chưa được apply lên database server. Cần migrate trước khi chạy image Notification mới, nếu không inbox transaction sẽ retry do thiếu bảng job/device.

## Blocker/cấu hình bên ngoài

1. Tạo Firebase project, tải native config thật, server ADC và APNs key/provisioning. Xem `PUSH_NOTIFICATION_SETUP.md`.
2. Khởi động/deploy backend có migration mới; dùng PATIENT test để xác nhận login/profile/list/detail Billing/inbox/ownership với dữ liệu thật.
3. Kiểm tra thiết bị Android/iPhone thật đủ các state, permission granted/denied, token rotate/logout/switch-account, duplicate và return navigation.
4. Checkout PATIENT, hủy/đổi lịch cần backend policy/ownership/idempotency; không tự mở quyền nhân viên. Các feature thiếu thiết kế cần mockup trước khi thêm màn hình.
5. Billing summary chưa có aggregation endpoint; dữ liệu lớn nên bổ sung backend summary. SSE inbox và polling foreground đã dùng cho cập nhật UI; không được gọi là push background.
6. `npm install` báo 32 dependency audit findings trong toàn services project; không chạy `audit fix --force` để tránh thay đổi hàng loạt ngoài phạm vi. Cần đánh giá riêng dependency tree, không suy ra tất cả do Firebase mới thêm.

## Bước tiếp theo

Ưu tiên cấu hình Firebase/APNs + migrate/deploy Notification, sau đó chạy test matrix thiết bị; đồng thời xác nhận Billing/inbox PATIENT với stack thật. Tiếp theo thống nhất checkout/hủy/đổi lịch. Các thiết kế mới và thứ tự ưu tiên có trong `MISSING_FRONTEND_SCREENS.md`.
