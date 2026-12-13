# Báo cáo refactor kiến trúc · 29/11/2026

## Trước thay đổi

Ứng dụng có `AppStore` chứa phiên đăng nhập, hồ sơ, danh sách lịch, lịch gần nhất và hàng đợi. Model/repository nằm chung trong các file lớn. `main.dart` chứa bootstrap, login và tab shell; `flow_screens.dart`, `tab_screens.dart`, `placeholder_screens.dart` ghép nhiều feature. Form đăng ký, chi tiết lịch và form hồ sơ có xử lý async ngay trong State của widget.

Working tree đã có thay đổi chưa commit từ các phiên trước. Đã lưu bản nguồn frontend hiện hành vào `build/baseline-20261129` trước khi sửa. Thư mục này là artifact local bị Git ignore, không chứa credentials backend. Không reset/revert thay đổi frontend/backend của người dùng.

## Kiến trúc mới

Giữ ChangeNotifier, tách theo feature và dùng constructor injection. API transport là service dùng chung; không tạo lớp service rỗng cho từng endpoint chỉ để đủ thư mục.

```text
lib/
  main.dart                         # bootstrap nhỏ
  app/
    app.dart                        # MaterialApp/session gate, xóa private Navigator
    di/app_dependencies.dart         # API client + repository injection
    theme/{app_theme,website_colors}.dart # theme và token sinh từ website
    viewmodels/app_view_model.dart   # điều phối session/feature, không giữ list nghiệp vụ
    views/main_tabs.dart             # shell 5 tab và điều hướng
  core/
    config/api_config.dart
    errors/api_exception.dart
    network/{api_client,json_response}.dart
    storage/session_storage.dart
    utils/formatters.dart
    viewmodels/view_model.dart       # disposal/revision guard cho async response
    widgets/{app_widgets,flow_page,feature_placeholder}.dart
  features/
    auth/{models,repositories,viewmodels,views}/
    profile/{models,repositories,viewmodels,views,widgets}/
    appointments/{models,repositories,viewmodels,views,widgets}/
    queue/{models,repositories,viewmodels,views,widgets}/
    billing/{models,repositories,viewmodels,views}/
    notifications/{models,repositories,services,viewmodels,views}/
    home/views/home_screen.dart
```

Các file root `app_data.dart`, `models.dart`, `design.dart`, `auth_screens.dart`, `tab_screens.dart`, `flow_screens.dart`, `placeholder_screens.dart`, `queue_widgets.dart`, `api/*.dart` giữ vai trò export tương thích; chúng không chứa bản triển khai nghiệp vụ trùng lặp. `AppStore` là alias của `AppViewModel` để giữ API gọi hiện có và kiểm thử. Không đổi state-management library.

## Trách nhiệm

| Thành phần | Vai trò |
|---|---|
| View | Render bố cục, TextEditingController, picker/dialog, chuyển route và chuyển input sang ViewModel. Không request HTTP trực tiếp. |
| SessionViewModel | Login, khôi phục phiên, Auth me, phân biệt thiếu hồ sơ và hết phiên, logout. |
| ProfileViewModel/ProfileEditorViewModel | Hồ sơ canonical, lưu/reload, busy/error/conflict; đọc avatar private theo phiên, giữ bytes giống nhau qua polling và loại response cũ. PatientAvatar render memory image/fallback và evict cache khi thay ảnh/dispose. Draft controller/confirm-discard thuộc View. |
| AppointmentsViewModel/AppointmentDetailViewModel | Filter, cursor, load/error, lịch sắp tới, tải chi tiết. |
| AppointmentCalendarViewModel | Tuần theo UTC+7, tải đủ các trang from/to/status độc lập với cursor danh sách, bỏ response tuần/filter cũ, giữ dữ liệu khi refresh nền lỗi. VM thuộc màn lịch, dispose theo phiên/route. AutoRefresh chỉ chạy khi thời khóa biểu đang hiển thị. |
| BookingViewModel/BookingRepository | Catalog/doctor/specialty, slots/quote, lựa chọn/timeout, hold và xác nhận idempotent. ViewModel thuộc form trong sub-tab, giữ draft qua đổi tab và dispose khi kết thúc phiên. |
| QueueViewModel | Self journey và thời điểm cập nhật; bỏ qua response cũ khi reset/dispose. |
| BillingViewModel/InvoiceDetailViewModel | Invoice list/detail, enum, cursor, tổng chỉ sau khi duyệt đủ trang. |
| NotificationsViewModel | Inbox pagination, unread count và sync read state từ server. |
| PushViewModel + PushGateway | Binding/permission/token lifecycle, dedup, payload và pending navigation. Gateway chứa Firebase/local-notification SDK. |
| Repository | Chọn route/DTO/envelope thực tế, parse model và phối hợp dữ liệu phụ như Doctor. |
| ApiClient | Transport, timeout, Authorization, single-flight refresh/rotation, retry một lần, storage và hook cleanup. |

## Bảo toàn hành vi

Theo yêu cầu mới, tab Lịch khám có thêm sub-tab đặt lịch dựa trên website; theme/logo lấy từ website qua `sync_website_brand.ps1`. Đây là phần mở rộng được yêu cầu sau đợt refactor, không phải bỏ luồng lịch cũ. Chi tiết ở `BOOKING_AND_WEBSITE_BRAND.md`.

- Giữ 5 tab, thứ tự tab, màu xanh bộ lọc, font Be Vietnam Pro, card/padding, navigation và các placeholder đã khôi phục theo yêu cầu.
- Dòng “Cập nhật lúc…” tiếp tục ở trong QueueCard.
- Giữ các luồng đăng nhập/đăng ký/onboarding/edit conflict/cursor đã làm việc. Sau bước chỉ tách kiến trúc, baseline 19 tests vẫn đạt trước khi nối API mới.
- Billing/inbox giữ bố cục cũ nhưng dùng dữ liệu thật vì backend hiện đã hỗ trợ. Các phần bị staff-only tiếp tục hiện placeholder, không bỏ component.
- Xóa private routes và memory khi hết phiên/logout; không để response cũ ghi dữ liệu sau chuyển tài khoản.

## DI và lifecycle

`AppDependencies` cho phép inject Dio/SessionStorage và repository. Push có `PushGateway` và `InstallationStorage` thay thế được trong tests. Mỗi ViewModel có revision/disposed guard; AppViewModel reset các feature khi session kết thúc. Widget dispose các form/detail ViewModel, controller và subscription do nó tạo; app coordinator dispose các feature toàn phiên. Native lifecycle và Navigator vẫn được View chuyển tiếp vì phụ thuộc Flutter UI.

## Nợ kỹ thuật còn lại

- Các View nhận coordinator `AppViewModel` để giữ constructor/UI hiện có; về sau có thể inject feature ViewModel trực tiếp để giảm coupling. Đây là facade mỏng, state thực đã tách theo feature.
- `AutoRefresh` ở core/widgets quản lý timer/lifecycle/RouteAware theo route đang hiển thị. `LiveUpdatesViewModel` quản lý SSE, reconnect/debounce; repository chỉ đọc stream. AppViewModel chọn các feature cần refresh theo tab. Không có HTTP request trực tiếp trong View. Edit form không tự reload để giữ draft.
- Summary Billing chưa có endpoint tổng hợp; hiện duyệt cursor đến hết mới hiển thị tổng, cần backend summary nếu dữ liệu lớn.
- Một số widget thuần render vẫn ghép trong `billing_screens.dart` và `queue_card.dart`; không cần tạo thêm abstraction cho widget nhỏ chưa tái sử dụng.
- Push chưa có Firebase/APNs/ADC thực tế; xem `PUSH_NOTIFICATION_SETUP.md`. Không thay DTO nghiệp vụ để mở quyền staff-only.
