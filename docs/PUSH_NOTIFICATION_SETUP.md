# Cấu hình push Android/iOS · 29/11/2026

## Trạng thái

Đã có code Flutter và backend để đăng ký token, gửi FCM và xử lý tap. **Chưa có Firebase project, public config app, ADC server hoặc APNs key của người dùng. Chưa gửi push thật và chưa kiểm tra trên điện thoại thật.** `PUSH_ENABLED` trong app và `NOTIFICATION_PUSH_ENABLED` trên server mặc định false. Thiếu push config không chặn login/hồ sơ/lịch/hóa đơn/inbox.

Firebase dùng làm dịch vụ chuyển push từ server tới thiết bị khi app đang ở nền hoặc đã đóng; iOS còn đi qua APNs của Apple. NestJS tiếp tục xử lý API, dữ liệu và nghiệp vụ. Bạn không cần chuyển database/backend sang Firebase; chỉ cần Firebase project để cấp cấu hình gửi/nhận push nếu bật tính năng này.

Backend cũ có RabbitMQ → Notification inbox/SMTP và SSE. Chưa có provider push mobile nên bổ sung Firebase Admin SDK. Chọn Firebase Messaging 16 + Firebase Core 4 để dùng registration token tương thích FCM HTTP v1/Admin SDK hiện tại; không dùng nhầm API direct-send Installation ID của bản SDK mới hơn. Local notifications 21 tương thích Flutter/Dart của repo.

## Luồng server → thiết bị

```mermaid
flowchart LR
  A[Domain event / RabbitMQ] --> B[Notification service]
  B --> C[(Inbox + MobilePushJob trong cùng transaction)]
  C --> D[Worker khóa job và kiểm tra device binding]
  D --> E[Firebase Admin / FCM]
  E --> F[Android OS]
  E --> G[APNs / iOS OS]
  F --> H[Tap → app → kiểm tra account/binding → route hiện có]
  G --> H
```

`MobilePushDevice`: installation UUID, account từ JWT, token, platform, binding UUID, active. `MobilePushJob`: notification + installation unique, binding snapshot, attempts/status/retry. Token không xuất hiện trong log hoặc report. Worker dùng ADC, không đưa private key vào mobile. Gửi thông báo lock screen chung, không gửi tên bệnh nhân/nội dung khám nhạy cảm qua FCM.

## Thiết lập Firebase

1. Tạo Firebase project thuộc tài khoản của bạn. Thêm Android app với applicationId `ptit.mhc.maternal_health_care`; thêm iOS app với bundle ID `ptit.mhc.maternalHealthCare` (đối chiếu signing thực tế nếu đã đổi).
2. Tải **file thật** `google-services.json` vào `android/app/google-services.json`. Gradle đã khai báo Google Services plugin và chỉ apply khi file tồn tại; không có file mẫu giả.
3. Tải **file thật** `GoogleService-Info.plist` vào `ios/Runner/`, thêm vào Runner target/resources bằng Xcode. Không chỉ copy file ngoài target.
4. Có thể dùng FlutterFire CLI để cấu hình theo project thật. Code cũng hỗ trợ `FIREBASE_APP_ID`, `FIREBASE_API_KEY`, `FIREBASE_PROJECT_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_IOS_BUNDLE_ID` qua dart-define; đây là cấu hình app public. Để nhận khi terminated, ưu tiên native config đúng và xác nhận background initialization trên thiết bị.
5. Bật FCM API/quyền server phù hợp. Dùng service account/workload identity với quyền gửi message cho đúng project.

Tham khảo chính thức: [Firebase Android setup](https://firebase.google.com/docs/android/setup), [Google Services plugin và file config](https://firebase.google.com/docs/android/google-services-plugin-and-file), [Flutter FCM setup](https://firebase.google.com/docs/cloud-messaging/flutter/get-started).

## Android

- INTERNET và POST_NOTIFICATIONS trong main manifest. Firebase auto-init tắt trước khi người dùng đăng nhập; service bật khi được sử dụng.
- Channel `antam_updates`, importance/priority high, sound mặc định, icon trắng `ic_notification.xml`. Không dùng launcher icon nhiều màu làm status bar icon.
- Desugaring đã bật bằng `desugar_jdk_libs:2.1.4`. Giữ Android cleartext chỉ debug; production origin HTTPS.
- Runtime notification permission dùng Firebase requestPermission (bao gồm Android 13+). Quyền bị từ chối không được đánh dấu là push ready.
- Thiết bị/emulator cần Google Play services phù hợp. Kiểm tra cấu hình release, notification icon khi shrink và ký app thực tế trước khi phát hành.

```sh
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080 --dart-define=PUSH_ENABLED=true
```

## iOS/APNs

- Runner có Push Notifications + Background Modes capability trong project, `aps-environment` theo build setting: development ở Debug, production ở Profile/Release.
- `UIBackgroundModes` gồm `remote-notification`; UNUserNotificationCenter delegate được gắn vào AppDelegate. Firebase swizzling bật. Không thêm private `.p8` vào Runner.
- Apple Developer: bật Push cho App ID, tạo/cập nhật provisioning profile; cấu hình signing team trong Xcode. Upload APNs key `.p8`, Key ID và Team ID vào Firebase Cloud Messaging settings. Thiếu bước này FCM không thay thế được APNs.
- iOS cần token APNs trước khi lấy FCM token; app giữ trạng thái đang chờ và thử lại khi resume. Xin quyền alert/badge/sound. iOS foreground presentation của Firebase tắt để local notification hiển thị đúng một lần.
- Build và kiểm tra trên Mac/iPhone; máy Windows này chưa xác nhận binary iOS hoặc provisioning.

## Backend và migration

Repo server: `C:\Users\TRUNGNG\Documents\DATN_maternal_healthcare_support_system`.

Đã thêm `services/apps/notification-service/src/push/*`, model Prisma và migration `20261129000000_mobile_push`. Notification event transaction tạo inbox + jobs cho các device đang active. Không thay route/DTO nghiệp vụ hiện có để mở quyền nhân viên.

```sh
# Trong services/, với NOTIFICATION_DATABASE_URL đúng môi trường:
npm ci
npx prisma generate --schema prisma/notification/schema.prisma
npx prisma migrate deploy --schema prisma/notification/schema.prisma
npx nest build notification-service
```

Migration mới chỉ được tạo và generate client/build local trong lần này; **chưa chạy migration lên database server**. Apply migration trước khi chạy image mới vì service tạo job trong transaction inbox. Quy trình Docker của repo có notification-migrate; rebuild cả migrator/service khi deploy.

Server env:

```dotenv
NOTIFICATION_PUSH_ENABLED=true
FIREBASE_PROJECT_ID=<project-thật>
GOOGLE_APPLICATION_CREDENTIALS=/run/secrets/firebase-service-account.json
```

Trong Docker, biến đường dẫn chỉ có hiệu lực nếu secret thực sự được mount vào container. Tạo Compose override ngoài Git, ví dụ:

```yaml
services:
  notification-service:
    volumes:
      - type: bind
        source: C:/secure/firebase-service-account.json
        target: /run/secrets/firebase-service-account.json
        read_only: true
```

Đường dẫn trên là ví dụ, không phải credential có sẵn. `.env.example` và Compose đã có biến enable/project/ADC. Không copy `.env`, ADC hay APNs key vào Flutter/assets/repository. ADC cũng có thể dùng workload identity của hạ tầng thay file JSON.

API mới qua gateway hiện có:

| Method | Path | Body / quyền / response |
|---|---|---|
| PUT | `/api/notifications/devices/{installationId}` | Bearer PATIENT; `{ "token": "<FCM-token>", "platform": "android" }` hoặc ios; trả `{installationId,bindingId}`. Không nhận accountId từ body. |
| DELETE | `/api/notifications/devices/{installationId}` | Bearer; deactivate chỉ binding thuộc auth user; 204. |

Inbox hiện có đã nối: GET `/api/notifications/in-app?page=1`, GET `.../unread-count`, POST `.../read-all`, POST `.../{id}/read`. Không dùng service JWT/gRPC trong mobile.

## Vòng đời token và chuyển tài khoản

Sau login/profile ready: initialize → permission → FCM token → installation UUID trong secure storage → PUT bằng JWT hiện tại. Server giữ binding ổn định cho cùng account/token; token đổi hoặc account đổi thì tạo binding mới. Nhiều installation cho một tài khoản được hỗ trợ; một provider token không liên kết nhiều account đồng thời.

Token-refresh stream serialize PUT để không chạy chồng với cleanup. Trước khi xóa session: DELETE binding không tự refresh đệ quy → cancel local notifications → delete FCM token. Đăng nhập tiếp theo lấy token/binding mới. Pending tap kiểm tra recipientAccountId và binding trước khi điều hướng; API detail còn kiểm tra quyền phía server.

Nếu logout offline, server có thể chưa nhận DELETE. Client vẫn xóa token và các thông báo local, giữ lỗi cleanup để chẩn đoán. Job trên server kiểm tra lại owner/binding/active dưới row lock ngay trước gửi. Thông báo **đã được FCM/APNs chấp nhận trước khi logout không thể thu hồi tuyệt đối**; do đó lock screen dùng nội dung chung và tap không mở dữ liệu của account cũ.

## Payload

Worker gửi notification payload nhìn thấy được, kèm data string:

```json
{
  "notification": {
    "title": "An Tâm Medical",
    "body": "Bạn có cập nhật mới từ phòng khám. Mở ứng dụng để xem."
  },
  "data": {
    "notificationId": "<UUID-notification>",
    "recipientAccountId": "<UUID-auth-account>",
    "bindingId": "<UUID-binding>",
    "resourceType": "appointment",
    "resourceId": "<UUID-entity>"
  }
}
```

FCM token do server thêm ở message target; không có URL điều hướng tùy ý. appointment → chi tiết lịch; invoice → chi tiết hóa đơn; queue → tab hàng đợi; resource chưa có màn hình/ID không hợp lệ → inbox. Chỉ route được allowlist; không dùng payload làm URL/webview hoặc request tới host khác.

## Foreground/background/terminated

| State | Hiển thị | Tap |
|---|---|---|
| Foreground | onMessage → kiểm account/binding/dedup notificationId → local notification; refresh inbox và dữ liệu liên quan | Payload local đi cùng router allowlist |
| Background | Notification payload do OS hiển thị; handler Dart không show thêm | onMessageOpenedApp → pending destination |
| Terminated | OS hiển thị theo quyền/hạn chế nền tảng; không cần socket app mở | getInitialMessage/local launch details → pending; đợi session/profile ready rồi điều hướng |

Worker có retry giới hạn/TTL 5 phút, khóa job tránh hai worker gửi đồng thời và record `SENT` nghĩa là provider chấp nhận, không phải thiết bị đã nhận. Unique job + Android tag/APNs collapse ID và client dedup giảm trùng. Crash sau provider accept nhưng trước DB commit vẫn có thể tạo gửi lại; không tuyên bố exactly-once với hệ thống bên ngoài.

## Kiểm thử thủ công sau cấu hình

1. Apply migration, deploy notification-service/gateway đúng config, bật push cả client/server.
2. Cài app có config thật, login PATIENT và cấp quyền; xác nhận PUT device 200 và binding active trong database mà không log token.
3. Tạo domain event hợp lệ bằng luồng clinic đã có, kiểm inbox record/job và provider status; không tạo endpoint public gửi push tùy ý.
4. Kiểm notification + tap với app mở, background và terminated trên Android/iPhone thật; xác nhận chỉ một banner cho mỗi thông báo.
5. Test permission denied, bật lại trong settings, token rotation/reinstall, hai thiết bị cùng account, logout online/offline và chuyển account A → B. Tap cũ của A không mở dữ liệu A khi B đăng nhập.
6. Kiểm notification expired/entity 404/403 → lỗi hoặc inbox an toàn; thử trường payload thiếu/không hợp lệ.
7. Test release signed + production APNs, không chỉ debug.

## Giới hạn nền tảng và bằng chứng hiện tại

Android force-stop cần mở app lại; iOS force-quit hạn chế background processing; data-only/silent delivery không bảo đảm, battery saver và mạng có thể trì hoãn. Người dùng từ chối quyền thì không có visible notification. Không dùng polling/SSE để tuyên bố đã hỗ trợ push khi app đóng. Xem [Firebase nhận message Flutter](https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages) và [Firebase gửi qua HTTP v1](https://firebase.google.com/docs/cloud-messaging/send/v1-api).

Đã có automated test cho payload allowlist, dedup foreground, cold-start pending, permission denied/re-enable, register/rotate/logout, ownership và worker. Các test dùng fake gateway/provider, không thay cho gửi thật qua FCM/APNs. Chưa có physical-device verification của push vì người dùng xác nhận chưa có Firebase project.
