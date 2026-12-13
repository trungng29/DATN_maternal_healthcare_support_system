# Đặt lịch mobile và đồng bộ nhận diện website · 29/11/2026

## Nguồn đối chiếu

Website trong repo `C:\Users\TRUNGNG\Documents\DATN_maternal_healthcare_support_system`:

- `frontend/src/modules/patient/pages/PatientBookingPage.tsx`: các bước, bộ lọc, hai chế độ bác sĩ, 14 ngày từ ngày mai, khung giờ sáng/chiều, kiểm tra hồ sơ, xác nhận, phiếu hẹn.
- `frontend/src/services/{appointment,catalog,doctor}.ts` và controller/DTO/service backend: route, body, quyền, envelope, idempotency và giá hiệu lực.
- `frontend/src/styles/tokens.css`, `patient-booking.css` và `PublicPortalHeader.tsx`: màu, font, tên TÂM AN HOSPITAL, slogan và logo.
- `frontend/public/brand/logo-symbol-clean.png` / `logo-full-clean.png`: asset gốc được copy nguyên byte. Hash và nguồn nằm trong `assets/brand/website-brand.json`.

Không cần sửa theme website để có giao diện đồng nhất: website là nguồn chuẩn cho palette/logo của mobile. Các thay đổi website/clinic-manager/doctor chưa commit được giữ nguyên. Bản mobile trước thay đổi lưu local tại `build/booking-brand-baseline-20261129`.

## Luồng đặt lịch

Trong tab **Lịch khám**, có hai sub-tab **Lịch của tôi** và **Đặt lịch khám**. Danh sách/chi tiết/filter/phân trang hiện có tiếp tục hoạt động. Draft đặt lịch được giữ khi đổi sub-tab hoặc tab chính trong cùng phiên.

| Bước website | Mobile |
|---|---|
| 1. Chọn dịch vụ | Tìm theo tên/mô tả, lọc chuyên khoa, 6 dịch vụ/trang. Chỉ đưa dịch vụ ACTIVE + bookingEnabled + chuyên khoa ACTIVE vào danh sách; loại COMING_SOON/TEMP_SUSPENDED/DISCONTINUED. Nút Tiếp tục cố định cuối màn hình. |
| 2. Bác sĩ & thời gian | Bệnh viện tự sắp xếp (`RANK`, `BASIC`) hoặc chỉ định bác sĩ (`DOCTOR`) thuộc chuyên khoa dịch vụ. Chọn ngày từ ngày mai đến 14 ngày tới theo UTC+7, khung giờ sáng/chiều, vô hiệu hóa slot không còn chỗ. |
| 3. Thông tin & xác nhận | Hồ sơ canonical của tài khoản đang đăng nhập; mở form sửa hồ sơ hiện có khi cần. Hiển thị ngày/giờ, dịch vụ/bác sĩ, giá cơ bản/phụ phí/tổng dự kiến từ resolver backend, nhập lý do khám tối đa 2000 ký tự. Hồ sơ chưa COMPLETE cần hoàn thiện trước khi gửi. |
| 4. Phiếu hẹn | Chỉ sau API tạo lịch thành công: mã hẹn có thể sao chép, thông tin/giá/status từ response server, mở chi tiết hiện có hoặc về Lịch của tôi. Đồng bộ danh sách và lịch sắp tới. |

App mobile đã có auth/onboarding trước khi vào các tab; phần đăng nhập/đăng ký tại bước 3 dành cho khách vãng lai của website được đảm nhiệm bởi luồng auth hiện có của app.

Thời gian 5 phút sau khi chọn slot là thời hạn **xác nhận lựa chọn** giống website, chưa phải giữ chỗ trên server. Chỉ khi người dùng bấm xác nhận, app tạo hold thật rồi chuyển hold thành appointment `channel: ONLINE`. UI thông báo khung giờ có thể thay đổi trước khi xác nhận. Không tự tạo lịch hoặc hold khi chỉ mở màn hình/chọn dịch vụ/chọn giờ.

## API đã nối

| Method | Gateway path | Sử dụng |
|---|---|---|
| GET | `/api/catalog/services` | Danh mục, pagination page/limit và lọc điều kiện đặt lịch |
| GET | `/api/doctors/specialties` | Chuyên khoa ACTIVE |
| GET | `/api/doctors` | Bác sĩ theo specialtyId, limit 100 như contract hiện có |
| GET | `/api/catalog/services/{serviceId}/estimate` | `doctorRankCode`, `at`, `currency=VND`; đọc giá và phụ phí hiệu lực |
| GET | `/api/appointment/bookable-slots` | serviceId, selectionMode, requestedDoctorId hoặc requestedRankCode, from/to +07:00, limit 50 |
| POST | `/api/appointment/slot-holds` | Body đúng CreateHoldDto; Idempotency-Key; account/patient lấy từ JWT, không gửi patientId tùy ý |
| POST | `/api/appointment/appointments` | holdId, ONLINE, reasonForVisit nếu có; Idempotency-Key |
| DELETE | `/api/appointment/slot-holds/{holdId}` | Hủy hold chưa chuyển đổi khi có lỗi xác định/không tiếp tục; backend kiểm tra owner |

Chi phí lấy từ API estimate cùng resolver backend dùng khi tạo hold, không lưu bảng phụ phí cố định trong app. Số tiền VND là integer, không chia 100; khoản trên bước xác nhận là dự kiến, phiếu hẹn lấy giá từ response server.

Mỗi giao dịch có key giữ chỗ và key tạo lịch riêng; giữ nguyên key và body qua retry 401/refresh. Khi mất kết quả do lỗi mạng/server, giữ hold/key/notes của lần xác nhận ban đầu, khóa sửa lựa chọn và cho thử lại đúng giao dịch. Replay vẫn được phép sau khi countdown local hết để lấy kết quả đã được server ghi nhận. SLOT_NOT_AVAILABLE/HOLD_EXPIRED trở về chọn giờ. Lỗi validation/eligibility xác định giải phóng hold và cho sửa thông tin.

Metadata/slots/quote có revision và request guard; response của lựa chọn cũ không ghi đè lựa chọn mới. Chặn xác nhận đồng thời. Availability tự revalidate khi bước chọn giờ đang hiển thị; giữ các cơ chế auto-refresh/lifecycle hiện có. Không mở quyền hủy/đổi lịch/checkout còn bị giới hạn ở backend.

## Màu và logo dùng chung

| Token website | Giá trị | Mobile |
|---|---|---|
| `--bg` | `#F6FAFD` | Nền app |
| `--deep` | `#0B4F9C` | Primary, CTA và heading thương hiệu |
| `--accent` | `#1677FF` | Accent |
| `--accent-soft` | `#EAF4FF` | Card/selection và nền cảnh báo |
| `--fg` | `#183153` | Chữ chính |
| `--muted` | `#6F7F8F` | Chữ phụ |
| `--border` | `#DFEAF3` | Viền |
| `--success` / `--success-soft` | `#20B486` / `#E9F8F2` | Trạng thái thành công |

Font Be Vietnam Pro dùng asset local. Login, trang chủ và phiếu hẹn sử dụng `BrandLockup` với logo gốc, wordmark TÂM AN HOSPITAL và slogan website. Tên hiển thị Android/iOS, launcher icons và foreground notification title dùng Tâm An Hospital. Package/bundle ID giữ giá trị hiện có để cập nhật app và giữ secure storage/phiên đăng nhập. Các nền hồng/đỏ nhạt tiếp tục dùng xanh nhạt theo yêu cầu trước.

```powershell
# Repo mobile, trên Windows:
powershell -File tool/sync_website_brand.ps1

# Khi repo website ở vị trí khác:
powershell -File tool/sync_website_brand.ps1 -WebsiteRoot C:\path\to\server\frontend
```

Script đọc token CSS, sinh `lib/app/theme/website_colors.dart`, copy nguyên logo, ghi hash manifest rồi đóng gói icon native bằng `generate_app_icons.ps1`. Không vẽ lại artwork. `AppColors` tham chiếu palette được sinh. Chạy lại script khi màu/logo website thay đổi; sau đó build lại app. Script không sửa source website.

**Quy định màu bổ sung ngày 29/11/2026:** [AGENTS.md](../AGENTS.md) cấm hồng/đỏ trong toàn bộ giao diện mobile, gồm cả chữ lỗi, viền, badge, thao tác và loading. Vì vậy mobile không nhập token danger của website; dùng `attention` xanh đậm và nền xanh nhạt. Script từ chối token nhập vi phạm trước khi ghi file. Mọi pull-to-refresh dùng `AppRefreshIndicator` xanh trên trắng; toàn bộ Material color-scheme roles được khai báo rõ, không sinh ngầm hồng tím. Quy định này được ưu tiên khi đồng bộ website.

## Kiểm chứng và giới hạn

- Analyzer sạch, 65/65 Flutter tests đạt, line coverage 3165/3756 = 84,27%. 16 tests mới kiểm tra filter, ngày UTC+7, quote thật theo rank, DTO/ownership, bước xác nhận duy nhất, hồ sơ thiếu, hết hạn/hết chỗ, double-submit, retry idempotent, refresh 401, lỗi eligibility/release, response cũ, quote lỗi, phân trang/draft và luồng 320px đến phiếu hẹn.
- Logo copy nguyên byte đã xác minh SHA-256. XML/plist, native icon assets và `git diff --check` được kiểm tra khi bàn giao. iOS chưa build trên Windows.
- Build debug split-per-ABI; kiểm tra app trên AVD `medium_phone` bằng phiên hiện có, đọc catalog/doctor/specialty/slot/estimate từ backend. **Không bấm xác nhận trên tài khoản thật để tránh thêm lịch và hóa đơn ngoài ý muốn.** Giao dịch hold/create/release được kiểm tra với HTTP adapter giả; chưa coi là live booking end-to-end.
- Nếu app bị kết thúc hoàn toàn khi chưa nhận được kết quả tạo lịch, key retry của draft hiện chưa persist qua lần khởi động mới; người dùng cần kiểm tra Lịch của tôi trước khi đặt lại. Hold chưa chuyển đổi tự hết hạn theo server. Đây là giới hạn cần cân nhắc cho bản production.
- Doctor list backend hiện trả tối đa 100 theo query và chưa thực thi cursor đầy đủ trong service; mobile dùng query chuyên khoa như source đã hỗ trợ. Nếu một chuyên khoa có hơn 100 bác sĩ cần hoàn thiện pagination backend trước khi mở rộng.
- Firebase/APNs/push thật và phát hành iOS vẫn cần cấu hình/test riêng; các bước này độc lập với đặt lịch.
