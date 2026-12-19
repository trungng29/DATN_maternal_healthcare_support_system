# Nhật ký triển khai ứng dụng

## 18/12/2026 · Đặt khám, lịch tuần và theo dõi số thứ tự

- Lịch tuần dùng nền để phân biệt ngày được chọn và ngày có lịch. Đã bỏ chấm dưới ngày, giữ số lịch trong nhãn đọc màn hình.
- Làm lại các bước chọn dịch vụ, bác sĩ, ngày giờ, xác nhận và phiếu hẹn. Có lọc chuyên khoa, hai cách chọn bác sĩ, hai tuần đặt khám, nhóm giờ sáng và chiều, giờ hết chỗ, tổng tạm tính, trạng thái khi giờ hẹn thay đổi hoặc lịch bị hủy. Giữ nguyên luồng giữ chỗ và xác nhận của ứng dụng.
- Danh sách chỉ hiện số trên lịch đã tiếp nhận hoặc đang khám có mã khớp với hành trình. Ưu tiên số đang gọi, đang phục vụ rồi đến số chờ. Tổng quan và chi tiết vẫn hiện kết quả cuối khi hết số hoạt động. Phân biệt chưa cấp số, chưa phân phòng, đã bỏ lượt, hủy số và hoàn tất một bước.
- Bản Android chính đã cài trên máy ảo. Kiểm tra danh mục 14 dịch vụ, lọc Sản khoa, chọn bác sĩ, thay ngày, chọn giờ và mở xác nhận. Đã bỏ bản nháp kiểm thử. Không xác nhận lịch trên hệ thống thật, không sửa backend. Đổi và hủy lịch ở ứng dụng vẫn là biểu mẫu xem trước.
- Bản kiểm thử riêng dùng `test/support/booking_preview.dart` và API giả để chạy qua đặt thành công, giờ hết chỗ, 7 trạng thái lịch, gọi số khi ở màn khác, mở hành trình, kết quả và lỗi tải. Chưa kiểm tra phát sự kiện SSE từ web hoặc thông báo hệ điều hành trên thiết bị thật trong lượt này. Đã gỡ bản kiểm thử sau khi chụp.
- Đã chạy `flutter analyze --no-pub` không có cảnh báo, 3/3 bài kiểm tra màu và 138/138 bài kiểm thử toàn bộ ứng dụng đạt. Kiểm tra `git diff --check` đạt. Thư viện tại `output/dat-kham-va-trang-thai-20261218/index.html` và `bo-anh-android.zip` có 77 ảnh PNG 1080 × 2400, gồm 8 ảnh danh mục và giờ khám của bản chính, 69 ảnh từ dữ liệu thử nghiệm. Đã kiểm tra mở ảnh, bộ lọc và phím chuyển ảnh ở 390 px và 1440 px. Tệp bằng chứng được lưu cục bộ, không đưa vào Git.

## 17/12/2026 · Rút gọn phiếu khám và làm mới Lịch khám, Chỉnh sửa hồ sơ

- Ảnh 1–5. `visit_overview.dart` chỉ hiện tên người khám. `visit_results.dart` bỏ phần chẩn đoán và chỉ số trùng phiếu PDF, gom các liên kết dưới tiêu đề “Kết quả khám bệnh”, bỏ dòng phụ, giờ tải và ngày kê đơn. `visit_invoices.dart` bỏ mã hóa đơn trên giao diện. Vẫn đối chiếu mã hóa đơn, người khám, lịch hẹn và hồ sơ khi tải.
- Ảnh 6–7. Hiện đủ CCCD trong hồ sơ cá nhân, biểu mẫu và xác nhận đặt khám. Chia biểu mẫu thành hai nhóm, hiển thị email chỉ đọc, giữ nút lưu ở cuối màn hình. Số điện thoại Việt Nam hiển thị đầu 0, gửi số hồ sơ theo định dạng +84. Không đổi dữ liệu người dùng khi kiểm tra trên máy ảo.
- Ảnh 8. `appointments_screen.dart` có nút đặt lịch, hai chế độ xem và bộ lọc. `appointment_tile.dart` làm nổi bật ngày và khung giờ theo giờ Việt Nam, giữ mã lịch hẹn, bác sĩ và phòng. `appointment_calendar_screen.dart` hiển thị ngày có lịch bằng chấm và giữ lưới giờ theo tuần.
- Đã kiểm tra trực tiếp trên máy ảo Android bằng phiên demo, bao gồm chuyển chế độ, lọc trạng thái, tuần trống, quay về hôm nay, mở ba PDF, hai hóa đơn, hồ sơ và bộ chọn ngày sinh. Ảnh trước và sau nằm tại `output/mobile-ho-so-lich-kham-20261217/index.html` trên máy, không đưa vào Git vì chứa thông tin cá nhân.
- `flutter analyze --no-pub` không có cảnh báo. `flutter test --no-pub` đạt 133/133, bao gồm 3 kiểm thử màu. Đã kiểm thử với dữ liệu giả cho thao tác lưu, xác thực số, CCCD bắt đầu bằng 0, bàn phím mở, phóng to chữ và phân công lại bác sĩ. Bản debug đã cài lên máy ảo. Chưa thử trên iOS hoặc điện thoại thật. Không sửa web hay backend.

## 17/12/2026 · Một trang chi tiết cho từng lịch khám

- Tổng quan, danh sách lịch khám, kết quả sau khi khám và thông báo thanh toán đều dẫn đến lịch hẹn tương ứng. Bỏ thẻ chi phí, nút “Chi phí lần khám” và mục “Lịch sử hóa đơn” ở Cá nhân. Không tải tổng hóa đơn khi mở ứng dụng. Vẫn hiển thị giá dịch vụ khi đặt mới.
- Đầu trang hiển thị trạng thái, mã hẹn có thể sao chép, giờ hẹn, thông tin người khám với số điện thoại và CCCD che bớt, bác sĩ, khoa, phòng và hình thức đặt. Hiển thị lý do đặt, lý do hủy, số đang gọi và các mốc thực tế khi có dữ liệu.
- Với lịch hoàn thành, hiển thị kết quả, chỉ số đo, phiếu khám và tệp cận lâm sàng, kế hoạch chăm sóc, đơn thuốc và lịch nhắc. Ẩn hướng dẫn dùng thuốc và thao tác nhắc trên đơn đã hủy hoặc bị thay thế. Mỗi hóa đơn có danh sách dịch vụ và trạng thái thanh toán ngay trong trang. Đối chiếu người khám, lịch hẹn và mã hồ sơ nếu có. Lỗi tải từng phần có thể thử lại.
- Đã mở cùng lịch hẹn từ Tổng quan và Lịch khám trên máy ảo Android với tài khoản demo, kiểm tra ba PDF, màn hình đặt giờ thuốc, hai hóa đơn, các mốc thời gian và mục Tài khoản. Ảnh đối chiếu được lưu cục bộ trong `output/chi-tiet-lich-kham-20261217/index.html`, loại khỏi Git vì có dữ liệu hồ sơ.
- `flutter analyze` không phát hiện vấn đề. Đạt 131/131 kiểm thử, gồm 10 kiểm thử mới và 3 kiểm thử màu. Có kiểm thử giao diện ở 320 dp với chữ phóng 160% và 411 dp, gọi lượt mô phỏng, lịch hủy, chờ phân công lại, phân trang hóa đơn, dữ liệu sai người và lỗi tải riêng từng phần. Đã build và cài bản debug từ `lib/main.dart`. Chưa kiểm tra trên iOS hoặc thiết bị thật. Không thay đổi web, backend hay dữ liệu khám. Đổi và hủy lịch vẫn ở chế độ xem trước như phiên bản cũ.

## 17/12/2026 · Tổng quan theo lịch và lượt khám

- Triển khai [thiết kế Tổng quan](docs/KE_HOACH_TONG_QUAN_MOBILE.md). Thẻ chính ưu tiên lượt tại viện, lịch hôm nay, lần vừa khám xong trong ngày và lịch tương lai. Chỉ hiển thị hai mốc có thật, giữ thông báo gọi số khi rời thẻ chính. Hiện mã hẹn trên phiếu riêng, kèm thao tác sao chép. Khi lịch không còn là lịch được theo dõi, mã đang mở sẽ ẩn.
- Tách lỗi tải lịch sử khỏi lỗi tải lịch hẹn. Người mới có hướng dẫn ba bước. Người đã khám có lối mở kết quả, xem lịch sử đã lọc và đặt tiếp. Hiển thị giờ thuốc theo UTC+7, gộp các thuốc cùng giờ, kiểm tra quyền nhắc trên thiết bị và phân biệt dữ liệu lưu tạm với lịch vừa đồng bộ. Không đánh dấu đã uống theo đồng hồ.
- Dùng ảnh gốc từ web cho thẻ cẩm nang. `url_launcher` mở trang công khai đã cấu hình qua `WEB_BASE_URL`. Câu hỏi gợi ý chỉ điền vào ô chat. Không đổi web, backend hoặc cơ sở dữ liệu.
- Kiểm tra trên máy ảo Android API 36 và [lưu 17 ảnh chụp](docs/previews/tong-quan-android/index.html). Bản QA dùng `test/support/home_preview.dart` với phản hồi API mô phỏng, gồm 10 tình huống. Cẩm nang và bộ chọn tuần được mở trên trang web cục bộ. Bản chính dùng `lib/main.dart` với phiên đăng nhập sẵn có.
- Flutter analyze không báo lỗi. 121/121 kiểm thử đạt, gồm 13 kiểm thử mới và 3 kiểm thử quy tắc màu. Kiểm tra giao diện 320, 360 và 412 dp với chữ phóng to, lỗi từng phần, lịch bị rút, chuyển trạng thái gọi số, khung giờ trùng và đổi ngày. Chưa kiểm tra trên iOS hoặc máy thật. Lần này không thực hiện lại giao dịch, quy trình khám liên thông hay đo thời điểm phát chuông.

## 17/12/2026 · Đồng bộ logo đăng nhập với navbar web

- Màn đăng nhập dùng nguyên tệp `logo-symbol-ui.png` của `PortalBrand`. Tên bệnh viện dùng Be Vietnam Pro 900, chữ HOSPITAL và cụm “yên tâm” dùng màu cam như trên web. Cả cụm thu nhỏ theo chiều rộng khả dụng. Giữ nguyên logo rút gọn trên phiếu hẹn và biểu tượng ứng dụng.
- Đã đối chiếu [navbar web](docs/previews/navbar-web-reference.png) với [màn đăng nhập Android](docs/previews/login-navbar-android.png), kiểm tra SHA-256 của biểu tượng và bổ sung kiểm thử ở chiều rộng 320 dp. Flutter analyze không báo lỗi, 108/108 kiểm thử đạt, gồm 3 kiểm thử màu. Đã gỡ bản QA và cài cập nhật bản chính trên máy ảo Android.

## 17/12/2026 · Kiểm thử liên thông và nhắc thuốc trên Android

- Chạy máy ảo Android API 36 bằng bản debug có hậu tố .qa khi đặt biến TAMAN_QA_INSTALL=1, giữ riêng phiên đang dùng. Đã cài lại APK chính và gỡ đúng bản QA sau khi kết thúc. Tài liệu đối chiếu cục bộ nằm trong [thư viện 184 ảnh và 5 video](output/kiem-thu-mobile-20261217/index.html) và [báo cáo kiểm thử](output/kiem-thu-mobile-20261217/BAO_CAO.md).
- Thử 4 lịch của một hồ sơ giả lập qua ứng dụng và web cục bộ. Một ca hoàn tất từ đặt, tiếp nhận, gọi 201-02 tại P.201, khám, thu thử hai khoản tiền mặt, xác minh hai tệp, đơn thuốc và trả kết quả. Ba lịch còn lại dùng để thử đặt hai chiều, dời và hủy. Không còn lịch thử sắp tới hoặc chuông chờ. Các bản ghi nghiệp vụ QA được giữ để đối chiếu.
- Bổ sung SSE lịch bệnh nhân bên cạnh SSE hộp thư, kết nối lại độc lập và làm mới dự phòng. Hiện thông báo gọi lượt trên mọi màn trong phiên mở. Kiểm tra lịch vừa theo dõi trước khi báo hoàn tất. Đồng bộ cả phiếu đặt thành công khi thay đổi trạng thái hoặc trở về từ chi tiết. Giữ lịch trong ngày theo UTC+7, tách nhóm lịch hủy, ẩn hành động chi phí rỗng khi hủy.
- Nhắc thuốc Android hoạt động độc lập với FCM. Người dùng chọn bật trên máy khi lưu. Hẹn từng mốc hữu hạn theo giờ Việt Nam, gộp trùng phút, tối đa 400 mốc gần nhất, cập nhật khi đồng bộ, ẩn tên thuốc và dọn thông báo khi xóa hết lịch hoặc đăng xuất. Nếu thiếu quyền báo chính xác, app cảnh báo việc báo trễ. Lúc 21:45 chạy nền ghi nhận trễ 33 ms. Lúc 22:00 tiến trình đã dừng, Android khởi chạy bộ nhận và ghi nhận trễ 2,966 giây. Nhật ký có phát âm thanh cho cả hai ca. Không đo loa thật.
- Web bệnh nhân ở worktree mvp từng giữ giờ cũ sau sự kiện dời và hiện chi phí tạm tính cho phiếu đã hủy không có hóa đơn. Sửa PatientAppointmentsPage.tsx, kiểm tra lại trên Vite và dựng lại riêng container frontend tại cổng 3000. Không sửa backend, gateway, chatbot hay schema. Không thay đổi dữ liệu trực tiếp bằng SQL.
- Flutter analyze sạch, 107/107 kiểm thử đạt, trong đó bộ quy tắc màu đạt 3/3. TypeScript sạch và Vitest đạt 233/233. Đã kiểm tra liên kết, giải mã ảnh, phát video và kiểm tra gói ZIP. Chưa thử iOS, máy thật, FCM gọi số khi đóng ứng dụng, khởi động lại thiết bị, ép dừng, tối ưu pin từng hãng, giao dịch ngân hàng, gửi email và mô hình sinh bên ngoài. API đổi/hủy dành cho nhân viên nên giao diện bệnh nhân vẫn là bản xem trước.

## 17/12/2026 · Ứng dụng bệnh nhân với ba tab

Thực hiện trong worktree `mobile` từ `8a6755d`. Không thay đổi web, gateway, backend, cấu trúc hay dữ liệu nghiệp vụ trong database. Những mục cũ bên dưới ghi lại các phiên bản trước.

### Thay đổi

- **Tổng quan, Lịch khám, Cá nhân** thay cho năm tab. Hiển thị lượt đang gọi trước các trạng thái chờ. Vé cũ không được mở nhầm lượt mới. Hàng đợi chỉ hiển thị thông tin máy chủ cung cấp. Truy cập hóa đơn từ Cá nhân, thông báo và từng lần khám.
- **Đặt lịch** tách thành màn riêng. Có thể quay về danh sách, tiếp tục hoặc bỏ bản nháp. Giữ theo dõi thời hạn và khóa chống gửi trùng. Bỏ yêu cầu tới đường dẫn báo giá không tồn tại. Đối chiếu giá với `PatientBookingPage.tsx`, lấy giá dịch vụ và cộng phụ phí cho bác sĩ được chọn. Không gửi giá tự tính để ghi giao dịch. Khi thiếu giá, app yêu cầu tải lại. Phụ phí di động phải đồng bộ khi quy tắc web thay đổi.
- **Hồ sơ** hiển thị địa chỉ toàn chiều ngang, định dạng số điện thoại, che CCCD và chỉ báo khi còn thiếu thông tin. Cho phép chọn hoặc xóa ảnh, sửa người liên hệ, đặt người ưu tiên, đổi mật khẩu và dán liên kết đặt lại mật khẩu. Back Android về đúng màn và hỏi trước khi bỏ thay đổi trên biểu mẫu hồ sơ.
- **Sau khám** tách kết quả và chi phí. Tra cứu tài liệu theo lượt khám, đọc PDF hoặc ảnh trong bộ nhớ bằng yêu cầu xác thực. Đơn đã hủy và đơn thuộc hồ sơ khác không tạo lời nhắc. Người dùng tự đặt thời gian theo đơn. Tổng quan hiển thị lịch trong ngày theo UTC+7. Chưa cài báo thức hệ điều hành.
- **Hóa đơn** phân biệt dịch vụ thực hiện với phụ phí bác sĩ. Biên nhận đã trả ẩn nút thanh toán. Thông báo kèm mã và số tiền khi có dữ liệu. Với dữ liệu một trang, lúc mở app giảm từ hai lượt lấy hóa đơn theo mã cũ xuống một lượt đo trong kiểm thử. Tổng công nợ vẫn duyệt đủ trang, dùng lại tối đa hai phút khi làm mới nền, tải lại khi có sự kiện hoặc kéo làm mới.
- **Trợ lý Tâm An** dùng kết nối riêng tới `/api/chat`, giữ mã phiên khách trong bộ nhớ, hiển thị Markdown, cảnh báo và phản hồi thiếu bằng chứng. Không gửi thông tin tài khoản hay hồ sơ cùng câu hỏi. Khi làm mới hoặc rời màn hình, app yêu cầu đóng phiên khách nếu đã nhận được mã phiên.
- **Build** dùng Flutter localizations tiếng Việt, image_picker, printing và flutter_markdown_plus. Ghim image 4.5.4 để tương thích archive do pdf yêu cầu. Tắt biên dịch Kotlin tăng dần vì bộ nhớ đệm Pub trên ổ C và dự án trên ổ D làm image_picker_android không biên dịch được.

### Xác minh

| Phạm vi | Kết quả |
| --- | --- |
| Kiểm tra mã | `flutter analyze --no-pub` sạch. Định dạng 49 tệp Dart không còn khác biệt. |
| Tự động | `flutter test --no-pub --reporter expanded` đạt 97/97, bao gồm 12 kiểm thử mới. `flutter test --no-pub test/color_policy_test.dart` đạt 3/3. Đã kiểm tra hồ sơ dài tại 320 dp × 160%, 360 dp × 130% và 412 dp × 100%. |
| Android | Build APK debug và cài đè giữ phiên trên emulator-5554. SHA-256 của tệp trên máy ảo khớp bản build, `b4b897f9fa0beacb5785943c58764d6ef885e6f0c94df4c711c62923f95f8697`. |
| Đặt khám qua gateway | Khám thai định kỳ ngày 18/12, hệ thống xếp lúc 09 giờ tạm tính 300.000 ₫, chọn bác sĩ hạng MASTER lúc 15 giờ tạm tính 450.000 ₫. Cả hai vào được bước xác nhận. Mở lại bản nháp giữ đúng lựa chọn, bỏ nháp trở về trạng thái ban đầu. Không bấm tạo lịch thật. |
| Kiểm tra bằng phiên demo | Mở danh sách, lịch tuần, hồ sơ, liên hệ, sửa hồ sơ, Back Android, thông báo, trợ lý, chi tiết lần khám, hai hóa đơn, phiếu tổng hợp, hai PDF cận lâm sàng, đơn và biểu mẫu đặt giờ. Mã in sẵn trong cả hai PDF mẫu khác mã của lần khám đang mở. Tệp trên máy chủ được giữ nguyên. |
| Dùng API giả lập | Ghi lịch, chống gửi trùng, gọi lượt, thông báo cũ, sửa liên hệ, gửi ảnh khi làm mới token, lưu và xóa lịch thuốc, tách tài khoản và phiên khách chatbot. Không gửi câu hỏi thật tới mô hình. |

**Giới hạn** — Chưa kiểm tra trên iOS, thiết bị thật, push của hệ điều hành hoặc quy trình tiếp nhận trực tiếp với nhân viên. Không thay đổi mật khẩu, ảnh, người liên hệ, đơn hoặc thông tin bệnh nhân thật. Quyền bệnh nhân vẫn chỉ cho xem trước hủy, đổi lịch và thanh toán trực tuyến. Đặt lại mật khẩu trên mobile dùng thao tác dán liên kết hoặc mã từ email.

[Chọn dịch vụ](./docs/previews/mobile-final/dich-vu.png) · [Chọn giờ và xem giá](./docs/previews/mobile-final/chon-gio.png) · [Trợ lý](./docs/previews/mobile-final/tro-ly.png)

## Lịch sử phiên bản trước

Nguồn thiết kế ban đầu là thư mục `D:\DATN_mobile_app\design_reference` giải nén từ Mobile-prototype.zip.

## Hiển thị lựa chọn đồng ý nghiên cứu trong luồng đặt lịch

- Khôi phục dấu tiếng Việt cho hai dòng mô tả của ô đồng ý sử dụng dữ liệu hỗ trợ dự đoán sinh non. Kiểm tra bằng Flutter Analyze cho màn hình đặt lịch, build APK debug và cài thành công trên máy ảo Android.

## Đồng bộ hiển thị avatar website/server ngày 29/11/2026

- Nguyên nhân: mobile chỉ vẽ initials, trong khi ảnh không nằm trong JSON GET hồ sơ. Đối chiếu `frontend/src/services/profileImages.ts`, `PatientProfilePage.tsx`, `UserChip.tsx` và `PatientsController`: website tải WebP nhị phân từ GET private `/api/patients/me/avatar`, owner lấy từ JWT. Patient service dùng error filter trả NOT_FOUND khi chưa có ảnh.
- Bổ sung chế độ binary cho ApiClient, giữ Bearer/header/chế độ bytes qua refresh 401 và kiểm tra session revision. Lỗi JSON của endpoint binary vẫn được giải mã để giữ status/code/requestId. PatientRepository đọc cùng endpoint website; 404 trả không có ảnh, lỗi khác không giả thành ảnh bị xóa.
- ProfileViewModel giữ avatar bytes theo phiên, tải ban đầu sau đăng nhập và đối soát cùng profile ở Tổng quan/Cá nhân qua polling/SSE/resume/refresh hiện có. Bytes không đổi giữ identity để tránh nháy/decode lại; ảnh đổi được thay, 404 sau khi xóa đưa về initials; lỗi mạng giữ ảnh trước và không chặn hồ sơ.
- Thêm `PatientAvatar` dùng chung hai vị trí: crop hình tròn bằng BoxFit.cover, chữ viết tắt khi chưa tải/chưa có/ảnh lỗi. Không tạo URL ảnh công khai, không đưa token vào URL và không lưu ảnh xuống disk. Widget evict MemoryImage khi thay ảnh/dispose; ViewModel xóa bytes khi reset/dispose và không nhận response cũ sau logout/đổi tài khoản.
- Chỉ nối phần **hiển thị** được yêu cầu. UI chọn/upload/xóa ảnh trên mobile tiếp tục là mục riêng trong `MISSING_FRONTEND_SCREENS.md`; không thay backend/website, không sửa ảnh hoặc dữ liệu trên server.
- Thêm 7 tests với WebP fixture: binary auth/401 retry, 404 và lỗi 403/503 JSON, giữ/thay/xóa bytes, giữ ảnh khi lỗi/empty body mà hồ sơ vẫn tải được, response cũ qua đổi tài khoản, ảnh hỏng/recovery và dùng chung ảnh trên hai tab + tự cập nhật. **85/85 tests đạt**, analyzer sạch, format và `git diff --check` đạt; build debug split-per-ABI thành công.
- Đã cài đè APK x86_64 mới trên `emulator-5554`, giữ phiên/dữ liệu. Quan sát trực tiếp screenshot xác nhận Tổng quan và Cá nhân cùng hiển thị ảnh có sẵn trên server thay initials. Log theo PID không có Flutter/plugin/fatal exception. Không upload/xóa ảnh thật; việc đổi/xóa/đổi account được kiểm tra bằng fixture, không sửa tài khoản đang lưu. Screenshot/log local: `build/avatar-native-{home,profile}.png`, `build/avatar-native.log`; logs build/test tại `build/avatar-*.log`. iOS chưa build trên Windows.
- Inventory vẫn 321 method/path: 12 EXISTING_WORKING, **16 INTEGRATED**, 4 PARTIALLY_INTEGRATED, **125 MISSING_FRONTEND**, 3 BLOCKED_BY_BACKEND, 161 NOT_APPLICABLE. Script audit và báo cáo/JSON đã cập nhật GET avatar; POST/DELETE avatar vẫn thiếu UI.

## Bỏ nhận diện đầu trang Tổng quan ngày 29/11/2026

- Theo yêu cầu, bỏ cụm logo/chữ TÂM AN HOSPITAL và khoảng cách kèm theo phía trên lời chào ở Tổng quan. Trang bắt đầu trực tiếp bằng lời chào và tên bệnh nhân; các phần lịch khám, hành trình, hóa đơn và thao tác vẫn giữ nguyên. Nhận diện ở màn đăng nhập/phiếu hẹn tiếp tục dùng component chung.
- Kiểm chứng: analyzer sạch, 8/8 tests hiện có về widget/rule màu đạt; build debug split-per-ABI thành công và cài đè lên máy ảo, giữ phiên/dữ liệu.

## Thêm thời khóa biểu trong Lịch của tôi ngày 29/11/2026

- Thêm nút chuyển **Danh sách / Thời khóa biểu** trong sub-tab Lịch của tôi. Danh sách vẫn mặc định, giữ card/chi tiết, cursor/Xem thêm và bộ lọc. Bộ lọc dùng chung cho hai cách xem; giữ lựa chọn chế độ/tuần/vị trí cuộn khi đổi tab trong cùng phiên. Sub-tab Đặt lịch khám và draft không bị thay thế.
- Lịch tuần thứ Hai–Chủ nhật theo giờ Việt Nam UTC+7: chuyển tuần, Hôm nay, Lịch gần nhất khi có dữ liệu, chọn ngày để cuộn đến cột tương ứng, số lịch mỗi ngày. Có trục giờ cố định bên trái, vuốt ngang qua các ngày và cuộn dọc theo giờ. Chỉ mở rộng khung giờ theo các lịch trong tuần để tránh phần trống dài. Chạm lịch mở màn chi tiết hiện có.
- Vị trí/thời lượng thẻ lấy từ startAt/endAt; lịch trùng giờ được chia làn. Độ rộng cột tăng khi có nhiều làn để các lịch vẫn có thể đọc/chạm; thẻ ngắn hiển thị nội dung vừa chỗ theo cỡ chữ, tooltip/screen reader giữ thông tin đầy đủ. Toàn bộ dùng palette xanh/xanh lá/hổ phách theo rule, không thêm hồng/đỏ.
- Thêm `AppointmentCalendarViewModel`, model/helper bố trí và widget grid riêng. Calendar gọi API hiện có với from/to của tuần, status và limit=100, duyệt đủ cursor, loại trùng ID và kiểm lại biên ngày/trạng thái. Query dựa ngày bắt đầu lịch theo contract backend; không phụ thuộc trang/cursor đang tải của danh sách, không thêm patientId hay quyền mới.
- Giữ cơ chế SSE/polling/resume và refresh xanh: calendar chỉ tự tải khi đang hiển thị, dừng khi ở danh sách/đặt lịch/tab khác/nền; bật lại sẽ đối soát dữ liệu. Response của tuần/filter cũ không ghi đè lựa chọn mới; lỗi phân trang không giả thành tuần đầy đủ/rỗng; refresh nền lỗi giữ dữ liệu cũ kèm thông báo.
- Sửa lỗi tràn chữ phát hiện ở thẻ lịch 30 phút trên màn 320px với cỡ chữ 140%. Kiểm tra thêm ranh giới UTC+7/cuối năm, tải đủ trang/lọc, lỗi trang sau, stale response, dữ liệu cũ khi mạng lỗi, đổi filter khi ẩn, làn trùng giờ/back-to-back, xem chi tiết/chuyển lại danh sách, đổi tuần/Hôm nay và pause/resume tải theo chế độ.
- **78/78 tests đạt**, analyzer không có issue, format đạt; build debug split-per-ABI thành công. Đã cài lên `emulator-5554`, giữ phiên/dữ liệu. Native QA đọc lịch có sẵn từ backend Docker đang hoạt động, chuyển sang tuần có lịch, chọn ngày, hiển thị các thẻ đúng giờ, chạm mở chi tiết và quay về thời khóa biểu. Không thấy Flutter/plugin/fatal exception trong log theo PID; không tạo/sửa/hủy lịch hoặc dữ liệu server. Không đổi source website/backend. iOS chưa build trên Windows.
- Artifact local: `build/timetable-{suite,analyze,build}.log`, `build/timetable-native*.xml/png/log`; ảnh widget test dùng dữ liệu giả tại `build/timetable-compact-preview.png`. Không đưa mock vào app.

## Loại bỏ hồng/đỏ và khóa quy định màu ngày 29/11/2026

- Sửa thiếu sót của lần đổi theme trước: token danger đỏ vẫn được nhập từ website; `ColorScheme.fromSeed` còn sinh hồng tím ở các role fixed. Xóa token danger khỏi palette mobile và script đồng bộ; đổi toàn bộ chữ lỗi, viền, badge, icon, nút thao tác và kết quả thanh toán sang `attention` xanh đậm. Giữ thông báo lỗi/icon/nhãn để trạng thái vẫn rõ nghĩa.
- Khai báo rõ toàn bộ Material color scheme, gồm error/tertiary/fixed/surface/inverse; tạo scheme trước `ThemeData`. Cấu hình progress xanh, track xanh nhạt, nền refresh trắng và viền/chữ validation xanh, cả khi input đang focus.
- Thêm `AppRefreshIndicator` xanh trên trắng và áp dụng ở Tổng quan, Lịch khám, chi tiết lịch, Hàng đợi, Hóa đơn, Cá nhân và `FlowPage` dùng chung cho các trang chi tiết/thông báo. Không còn để pull-to-refresh tự chọn màu mặc định.
- Thêm rule bắt buộc tại [AGENTS.md](AGENTS.md), liên kết trong README. Script sync bỏ qua danger và từ chối màu nhập vi phạm trước khi ghi file. Đã thử palette website không hợp lệ trong fixture local: script báo lỗi và hash palette/manifest/logo không đổi. Logo gốc website tiếp tục giữ nguyên.
- Thêm 3 regression tests tại `test/color_policy_test.dart`: quét token màu source/native, kiểm tra màu theme đã resolve, kiểm tra pixel loading trong lúc kéo và lúc đang refresh thật bằng callback chờ. Test source đã thất bại trên code trước sửa, sau sửa đạt; kiểm tra theme còn phát hiện role `tertiaryFixed` sinh hồng tím để loại bỏ.
- Kiểm chứng: **68/68 tests đạt**, `flutter analyze` không có issue, format và `git diff --check` đạt. Build debug split-per-ABI thành công; đã cài đè APK x86_64 mới và cold-start trên `emulator-5554`, giữ phiên/dữ liệu. Không thấy Flutter/plugin/fatal exception trong log theo PID. Backend `localhost:8080/health` timeout, app hiện màn lỗi kết nối màu xanh nên chưa kiểm tra native pull-to-refresh trên dữ liệu thật; hai pha kéo/loading đã kiểm tra pixel bằng widget test. Không tạo/sửa dữ liệu server. Website/backend không thay đổi trong đợt này.

## Sub-tab đặt lịch và đồng bộ website Tâm An ngày 29/11/2026

- Đối chiếu source `PatientBookingPage.tsx`, services, controller/DTO và nhận diện `PublicPortalHeader.tsx`/`tokens.css` của website. Thêm **Lịch của tôi / Đặt lịch khám** trong tab Lịch khám, giữ danh sách/chi tiết/filter/placeholder và các thay đổi chưa commit. Baseline mobile trước đợt này lưu ở `build/booking-brand-baseline-20261129`.
- Booking theo cùng trình tự website: dịch vụ (search/chuyên khoa, 6 mục/trang) → bệnh viện tự sắp xếp hoặc chỉ định bác sĩ, ngày/giờ → kiểm tra/chỉnh sửa hồ sơ và lý do khám → xác nhận → phiếu hẹn có mã sao chép, chi tiết và quay về danh sách. Nút Tiếp tục bước chọn dịch vụ cố định cuối màn hình. Draft giữ khi đổi sub-tab/tab trong cùng phiên.
- Nối 8 endpoint catalog/specialty/doctor/estimate/slots/hold/create/release. Giá VND lấy theo resolver backend/rank/thời điểm, ngày khám là ngày mai đến 14 ngày tới theo UTC+7. Chỉ tạo hold và appointment ONLINE sau khi người dùng xác nhận, không gửi patientId tùy ý. Stable Idempotency-Key và body giữ qua refresh 401/retry; chặn double submit, xử lý hết chỗ/hết hạn/eligibility và không nhận response của lựa chọn cũ.
- Thời hạn 5 phút sau chọn giờ là thời gian xác nhận local giống website; hold thật chỉ được tạo khi xác nhận. Trạng thái chưa nhận được kết quả giữ nguyên giao dịch để thử lại; hiện key draft chưa persist qua lần app bị kết thúc hoàn toàn, cần kiểm tra Lịch của tôi trước khi đặt lại.
- Dùng đúng logo gốc website, tên **TÂM AN HOSPITAL**, slogan và token màu. Áp dụng vào login, trang chủ, phiếu hẹn, tên hiển thị và launcher icons Android/iOS. Font Be Vietnam Pro giữ asset local. Nền cảnh báo dùng xanh nhạt theo yêu cầu bỏ màu hồng trước.
- Thêm `tool/sync_website_brand.ps1`: đọc `frontend/src/styles/tokens.css`, sinh `website_colors.dart`, copy nguyên logo, ghi hash manifest rồi đóng gói icon native. Hash source logo và bản mobile khớp; script không sửa website.
- Kiểm chứng: analyzer sạch, **65/65 Flutter tests đạt** (16 tests mới booking), coverage dòng **3165/3756 = 84,27%**; build debug split-per-ABI thành công. Đã đọc danh mục thật trên máy ảo với backend Docker, giữ phiên/dữ liệu. Không tự tạo lịch thật bằng tài khoản đang lưu; hold/create/release được kiểm thử bằng adapter giả. Native QA/build chi tiết ở báo cáo kiểm chứng.
- Build release kiểm tra compile/R8 cũng thành công (54,9 MB; origin ví dụ và debug signing, chưa phải bản phát hành). Native QA: doctor/slots/estimate trả 200, bảng giá render từ response, slots revalidate mỗi khoảng 15 giây; chưa bấm xác nhận thật. XML/plist/icon dimensions/opacity/hash và diff check hợp lệ. Các Material surface/container được map về palette website, giữ các nền trung tính/xanh theo yêu cầu.
- Inventory: 321 method/path theo service; 12 EXISTING_WORKING, **15 INTEGRATED**, 4 PARTIALLY_INTEGRATED, 126 MISSING_FRONTEND, 3 BLOCKED_BY_BACKEND, 161 NOT_APPLICABLE. Đặt lịch được loại khỏi báo cáo màn hình thiếu. Không thay đổi endpoint/quyền/backend hay source website chưa commit trong đợt này.
- Tài liệu bàn giao: [BOOKING_AND_WEBSITE_BRAND.md](docs/BOOKING_AND_WEBSITE_BRAND.md), API inventory, kiến trúc, màn hình thiếu và báo cáo kiểm chứng đã cập nhật.

## Bỏ nền hồng/đỏ nhạt ngày 29/11/2026

- Loại màu `redSoft` cũ khỏi palette; đổi nền thẻ lỗi, nút thao tác, trạng thái, icon và kết quả thanh toán sang `blueSoft` (`#DCEEFF`).
- Cấu hình `ColorScheme.errorContainer` sang xanh nhạt để widget Material không sinh lại nền hồng mặc định. Giữ bố cục và hành vi hiện có.
- Kiểm chứng: analyzer sạch, 49/49 tests đạt, format và `git diff --check` đạt; build APK debug split-per-ABI thành công. Đã cài đè bản x86_64 lên máy ảo `medium_phone`, giữ phiên/dữ liệu.

## Tự động cập nhật dữ liệu ngày 29/11/2026

Khắc phục việc phải vuốt refresh mới thấy dữ liệu thay đổi. Trước sửa, timer chỉ tải Queue/inbox ở Tổng quan và Hàng đợi; các tab khác, chi tiết và quay lại app chưa được đồng bộ đầy đủ.

- Nối SSE hiện có `GET /api/notifications/in-app/stream`, nhận event `notification.inbox.changed` bằng Bearer token. Dùng cùng single-flight auth refresh; đọc stream có heartbeat, tự reconnect với backoff 2/5/10/20/30 giây và reconcile sau kết nối lại. Gom event trong 250 ms, không dùng payload làm dữ liệu nghiệp vụ hoặc route tùy ý.
- Thêm `AutoRefresh` theo route/lifecycle: tải lại ngay khi chuyển tab, quay lại từ trang khác hoặc resume; kiểm tra dự phòng mỗi 15 giây khi route đang hiển thị. Áp dụng cho cả năm tab, chi tiết lịch/hóa đơn và inbox. Đóng SSE/dừng timer khi xuống nền, logout hoặc dispose. Không tải đè draft đang sửa hồ sơ.
- Background refresh giữ card/dữ liệu hiện có, bộ lọc, các trang đã tải và scroll position; không xóa list hoặc thay bằng skeleton theo mỗi nhịp. Dữ liệu chỉ đổi sau khi tải thành công; lỗi giữ lần tải trước. Chặn request chồng và gom thêm một lần refresh nếu event tới khi đang tải.
- Không cần Firebase để cập nhật khi app đang mở. Notification inbox SSE chỉ phát một số thay đổi của account; các thay đổi chưa có event, Queue position, hồ sơ... được kiểm tra qua polling dự phòng. SSE/polling không thay thế push khi app đóng.
- Thêm 10 tests trong `test/auto_refresh_test.dart`: framing SSE bị chia chunk/CRLF/heartbeat, Bearer + refresh token, debounce/reconnect/cancel, foreground/background/resume, route che/khi quay lại, coalescing, giữ phân trang/filter và tự đổi UI lịch khám không vuốt.
- Kết quả: **49/49 Flutter tests đạt**, analyzer sạch, format và `git diff --check` đạt; line coverage **2409/2932 = 82,16%**. Build debug split-per-ABI thành công. APK x86_64 khoảng 76 MB (decimal) đã cài đè thành công lên AVD `medium_phone`, giữ phiên/dữ liệu, không cần xóa app hoặc dữ liệu AVD.
- Kiểm tra runtime với Docker đang chạy: gateway health 200; app đọc profile/lịch/hóa đơn/inbox thành công. Log gateway thấy profile được tự đọc ở các mốc cách nhau 15 giây, SSE authenticated trả 200 khi xuống nền; không có Flutter/plugin/fatal exception trong log theo PID. Chỉ đọc dữ liệu, không tạo/sửa hồ sơ, lịch, hóa đơn hoặc notification để ép event. Chưa kiểm chứng một thay đổi nghiệp vụ được tạo từ thiết bị/portal khác chạy trọn đường qua broker → SSE → UI.
- Inventory hiện có 321 method/path: 12 EXISTING_WORKING, **7 INTEGRATED**, **4 PARTIALLY_INTEGRATED** (2 device routes và 2 stream ngoài inbox chưa nối). Phần backend không thay đổi trong đợt này; Firebase/APNs/iOS device tests vẫn là bước riêng.

## Kiểm thử lại và sửa lỗi ngày 29/11/2026

Kiểm tra lại toàn bộ source Flutter, bộ test hiện có, cấu hình native, build Android và phần Notification backend đã sửa. Giữ các thay đổi chưa commit và các component/placeholder. Các mục triển khai phía dưới là lịch sử; kết quả đợt này xem [báo cáo kiểm chứng](docs/IMPLEMENTATION_VERIFICATION_REPORT.md).

Đã thêm test tái hiện, xác nhận test thất bại trước khi sửa và đạt sau khi sửa cho 7 lỗi:

| Lỗi | Cách sửa |
| --- | --- |
| Login trả chậm sau logout có thể lưu lại token của phiên đã hủy. | AuthRepository chụp session revision trước login; ApiClient chỉ nhận session khi revision còn đúng. |
| Response `/auth/me` của account A đến sau khi chuyển sang B có thể xóa session B. | Kiểm revision trước khi trả response authenticated, gồm cả response sau retry 401; response cũ bị loại trước khi repository xử lý. |
| Cleanup chờ native/device xong có thể xóa session mới vừa được tạo. | Tăng revision trước khi chờ cleanup; chỉ xóa memory/storage nếu vẫn là đúng revision đó. Refresh đang chờ của phiên cũ không được dùng chung với phiên mới. |
| Inbox tải chậm sau reset vẫn phát sinh request unread-count bằng phiên tiếp theo. | Kiểm revision/request ngay sau khi nhận trang inbox, trước request kế tiếp. |
| Tắt quyền notification trong Settings nhưng resume vẫn báo ready. | Kiểm lại permission mỗi lần activate/resume; khôi phục ready đúng khi được bật lại, kể cả token/binding không đổi. |
| Payload thiếu binding có thể được nhận khi binding local cũng đang null. | Chỉ nhận foreground/tap khi push ready, binding local khác null và account/binding khớp. |
| Native foreground notification còn chờ có thể xuất hiện sau khi logout đã clear. | Đưa hiển thị foreground vào cùng hàng đợi tuần tự với register/logout; clear chạy sau thao tác hiển thị đang thực hiện. |

Kết quả Flutter: **39/39 tests đạt**, analyzer sạch, format đạt; coverage dòng Dart **2143/2698 = 79,43%**. Các nhánh cần Firebase/native thật chưa được xác nhận bằng coverage này. Build debug/release và kiểm tra emulator được ghi chi tiết trong báo cáo kiểm chứng; bản release kiểm tra dùng `API_BASE_URL=https://example.invalid`, không phải cấu hình phát hành.

Build debug và release đều thành công. Đã cài và cold-start cả hai APK cuối trên AVD riêng Android 36, hiển thị đúng login và validation form trống, không thấy Flutter/plugin/fatal exception. AVD tạm đã được tắt/xóa; không sửa dữ liệu AVD `medium_phone` cũ. Lỗi thiếu dung lượng AVD ở lần trước được vượt qua bằng AVD riêng. Ảnh và log tại `build/retest-*` chỉ là artifact local. XML Android, plist/entitlements iOS, Compose config, format và `git diff --check` đạt. Notification-service build thành công. iOS/push thật/API live vẫn cần môi trường và credentials như ghi trong báo cáo.

Bổ sung 6 integration tests backend dùng PostgreSQL tạm, migrate đủ 5 migration Notification rồi chạy toàn bộ bộ test Notification: **40 passed, 6 skipped**. Xác nhận SQL advisory lock, đăng ký đồng thời/idempotent, ownership, token chuyển installation, stale binding, hai worker tranh cùng job, invalid-token và retry. FCM được fake; không gửi push thật. Script `services/scripts/run-notification-push-integration.cjs` trong repo server tạo DB riêng `codex_mobile_push_test`, không dùng URL database thật, dừng PostgreSQL và xóa đúng thư mục test khi xong. Database ứng dụng chưa chạy migration.

## Refactor MVVM, tích hợp API và hạ tầng push ngày 29/11/2026

Trạng thái mới nhất nằm ở mục này; các ghi chú ngày 07/11 phía dưới là lịch sử. Đã giữ các thay đổi chưa commit của người dùng, lưu bản frontend trước refactor trong `build/baseline-20261129`.

- Tách source thành `app/`, `core/`, `features/{auth,profile,appointments,queue,billing,notifications,home}`. Giữ ChangeNotifier; constructor DI, ViewModel theo feature, repository và transport riêng. Root files giữ export/alias tương thích, không giữ implementation trùng lặp.
- Giữ năm tab, style, màu xanh filter, các component và dòng thời gian cập nhật trong card. Sau bước tách kiến trúc, baseline 19 tests vẫn đạt.
- Source backend mới đã có Billing PATIENT ownership và Notification REST inbox. Đã nối GET hóa đơn list/detail, pagination/enum/chi phí, summary sau khi duyệt đủ trang; inbox/unread/read-one/read-all và điều hướng theo resourceId. Phần hóa đơn đọc và thông báo không còn là mock/preview. Tra chuyên khoa từ Doctor response theo specialtyId.
- Hủy/đổi lịch và checkout vẫn staff-only: giữ component/form xem trước, khóa xác nhận; thống kê Queue/preparation thiếu dữ liệu tiếp tục placeholder. Không đổi contract nghiệp vụ chỉ để tiện frontend.
- Thêm Firebase/local notification gateway và PushViewModel: permission, foreground local display, OS-visible background/terminated notification payload, token rotation, register/remove association, account/binding checks, dedup và pending navigation. Background handler không show lặp notification đã do OS hiển thị.
- Chỉnh Android manifest/channel/icon/desugaring, conditional Google Services config; iOS delegate, remote-notification background mode, Push capability và aps-environment theo build. Chưa có file Firebase thật hoặc APNs credentials.
- Bổ sung tối thiểu trong repo NestJS: PUT/DELETE `/api/notifications/devices/{installationId}`, Prisma MobilePushDevice/MobilePushJob, migration `20261129000000_mobile_push`, worker Firebase Admin, enqueue job cùng inbox transaction, retry/TTL và ownership/binding kiểm tra lại trước gửi. `.env.example`/Compose có biến cấu hình; mặc định delivery tắt.
- Người dùng xác nhận chưa có Firebase project. Chưa gửi push thật, chưa chạy migration trên database server, chưa kiểm tra push trên Android/iPhone thật. Cần hoàn tất external setup theo `docs/PUSH_NOTIFICATION_SETUP.md`.
- Tại thời điểm kiểm tra, gateway `localhost:8080/health` không kết nối được và `docker ps` không có container đang chạy; không tuyên bố các API mới đã kiểm chứng live. Không tạo tài khoản hoặc sửa dữ liệu bệnh nhân trên server.
- Tạo đủ năm báo cáo: kiến trúc, inventory API, màn hình thiếu, cấu hình push và kiểm chứng; source inventory có JSON kèm script tái tạo `tool/audit_backend.py`.
- Kiểm kê 321 method/path theo service (gồm nội bộ/nhân viên/health): giữ 12 integration cũ, thêm 6 endpoint Billing/inbox; 2 endpoint device cần cấu hình push và 3 endpoint SSE chưa nối client được ghi PARTIALLY_INTEGRATED. Có 130 MISSING_FRONTEND, 3 BLOCKED_BY_BACKEND, 165 NOT_APPLICABLE; không coi toàn bộ inventory là API dành cho mobile.
- Kiểm chứng cuối: format và analyzer đạt; 32/32 Flutter tests đạt; build APK debug thành công. Notification-service build đạt; Jest 34 passed, 6 skipped. XML/plist và Compose config hợp lệ. Cài APK lên emulator, khôi phục phiên cũ và hiển thị lỗi kết nối đúng khi backend tắt; chưa build iOS trên Windows.

Các kết quả kiểm tra cuối của phiên được cập nhật trong [docs/IMPLEMENTATION_VERIFICATION_REPORT.md](docs/IMPLEMENTATION_VERIFICATION_REPORT.md). Các bảng placeholder cũ dưới đây chỉ còn áp dụng cho phần chưa được API mới thay thế.

## Tích hợp NestJS ngày 07/11/2026

Đối chiếu `docs/integration/flutter-mobile-api-contract.md` do agent repo NestJS cung cấp ngày 07/11/2026. App đã chuyển các chức năng được hỗ trợ sang API qua Kong gateway. Theo yêu cầu giữ component, app hiện có năm tab: Tổng quan, Lịch khám, Hàng đợi, Hóa đơn, Cá nhân. Các phần chưa có backend/quyền PATIENT được giữ dưới dạng placeholder; xem bảng nối backend bên dưới.

### Chức năng đã triển khai

| Nhóm | Thay đổi |
| --- | --- |
| Kết nối | Thêm Dio, cấu hình `API_BASE_URL`, timeout và chuẩn hóa lỗi theo từng response của Auth/Patient/Appointment/Queue. Base URL không có hậu tố `/api`. |
| Xác thực | Login bằng email/mật khẩu thật, chỉ chấp nhận role `PATIENT`. Đăng ký thật rồi tự đăng nhập để hoàn thiện hồ sơ. Form quên mật khẩu gửi yêu cầu thật; chưa có luồng reset token qua deep link native. |
| Phiên đăng nhập | Secure storage lưu một cặp access/refresh token theo API origin. Khôi phục phiên khi mở app; gom refresh đồng thời, lưu cặp token đã xoay và retry request tối đa một lần. 403 không refresh. |
| Đăng xuất/hết phiên | Xóa dữ liệu bệnh nhân trong bộ nhớ và toàn bộ route riêng tư. Ngăn response đến muộn khôi phục dữ liệu của tài khoản trước. Logout xử lý response 204 không body. |
| Hồ sơ | Dùng GET/PUT `/api/patients/me`; 404 `PATIENT_PROFILE_NOT_FOUND` mở form hoàn thiện hồ sơ. PUT gửi đúng DTO, giữ `nationalId`, dùng `version` khi sửa; 409 giữ nội dung đang sửa và yêu cầu xác nhận tải lại. Hỗ trợ số điện thoại `0...` và `+84...`. |
| Lịch khám | Đọc danh sách/chi tiết, đủ bảy trạng thái backend và nhãn dự phòng, phân trang bằng `cursor`. Tra tên bác sĩ qua Doctor API. Trang chủ truy vấn lịch sắp tới riêng để không phụ thuộc bộ lọc/trang lịch sử. |
| Hàng đợi | Chỉ gọi self journey; parse protobuf Timestamp và version string. Chỉ coi 404 `ACTIVE_JOURNEY_NOT_FOUND` là chưa có lượt khám. Polling 20 giây ở Tổng quan/Hàng đợi khi app ở foreground; dừng khi mở route khác hoặc xuống nền. |
| Giao diện | Thêm trạng thái loading, rỗng, lỗi và thử lại theo từng nhóm dữ liệu. Giữ bố cục thống kê hàng đợi, hóa đơn/thanh toán, thông báo và các thao tác hủy/đổi lịch; những giá trị chưa có dữ liệu hiển thị “—”, thao tác chưa được phép dùng placeholder. |

Không còn dùng thông tin đăng nhập bất kỳ hoặc hồ sơ bệnh nhân mẫu làm dữ liệu của phiên thật. Hồ sơ/lịch khám giữ trong bộ nhớ; khi mở lại app sẽ tải từ backend, còn token được lưu bằng secure storage.

### Cấu trúc và cấu hình nền tảng

- [lib/api/api_client.dart](lib/api/api_client.dart): transport, URL, lỗi, secure storage và refresh phiên.
- [lib/api/repositories.dart](lib/api/repositories.dart): repository Auth/Patient/Appointment/Queue, parse response riêng theo domain và bổ sung tên bác sĩ.
- [lib/models.dart](lib/models.dart): model theo contract, trạng thái và parser ngày/giờ. Auth user ID được giữ riêng với Patient ID; số tiền VND không chia 100.
- [lib/app_data.dart](lib/app_data.dart): giữ `ChangeNotifier`, thay dữ liệu hard-code bằng trạng thái và kết quả API.
- `lib/main.dart`, `lib/auth_screens.dart`, `lib/tab_screens.dart`, `lib/flow_screens.dart`: bootstrap, điều hướng, form và các màn hình sử dụng dữ liệu thật.
- Android: INTERNET permission trong main manifest, HTTP cleartext chỉ bật ở debug, tắt backup để tránh khôi phục secure storage mà thiếu khóa thiết bị.
- iOS: thêm `Runner.entitlements`, cấu hình Keychain cho Runner và `Info-Debug.plist` riêng cho HTTP local. Profile/Release giữ ATS mặc định; chưa build iOS trên Windows.
- [README.md](README.md) ghi cách chạy local/LAN/production; [docs/backend-integration.md](docs/backend-integration.md) ghi endpoint và những việc phía backend cần bổ sung.

### URL và cách chạy

| Môi trường | API base URL |
| --- | --- |
| Android Emulator | `http://10.0.2.2:8080` — mặc định trong debug |
| Điện thoại thật cùng LAN | `http://<IPv4-máy-chạy-Docker>:8080` |
| iOS Simulator, Docker cùng Mac | `http://localhost:8080` |
| Production | Domain HTTPS thực tế; truyền qua `API_BASE_URL` |

```sh
flutter emulators --launch medium_phone
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

Backend Docker cần đang chạy và công bố gateway port 8080. Dùng tài khoản PATIENT thực sự tồn tại trong database. Thay `API_BASE_URL` cần chạy lại app; release yêu cầu cấu hình origin HTTPS hợp lệ. Android vẫn dùng signing debug từ template, cần cấu hình ký riêng trước khi phát hành.

### Kết quả kiểm tra

| Kiểm tra | Kết quả và phạm vi |
| --- | --- |
| `flutter analyze` | Không có vấn đề. |
| `flutter test` | 16 kiểm thử đạt: 11 kiểm thử API/state và 5 kiểm thử widget, sử dụng HTTP adapter giả và storage trong bộ nhớ. |
| `flutter build apk --debug` | Thành công; APK tại `build/app/outputs/flutter-apk/app-debug.apk`. |
| Cấu hình Android/iOS | Manifest Android và các plist/entitlements iOS parse hợp lệ; không thay thế kiểm tra binary iOS. |
| Gateway từ máy host | `GET http://localhost:8080/health` trả 200. Health này chỉ xác nhận Auth/gateway đáp ứng. |
| Khởi động Android | Cài APK và mở trên AVD `medium_phone`; màn hình đăng nhập hiển thị bình thường, không thấy `E/flutter`, `MissingPluginException` hoặc `PlatformException` trong log kiểm tra. |
| Kết nối từ app đến Docker | Thử một lần đăng nhập bằng email giả thuộc miền `.invalid`; app nhận và hiển thị “Email hoặc mật khẩu không đúng.”, xác nhận gọi được gateway qua `10.0.2.2:8080`. |

Các kiểm thử bao gồm refresh đồng thời và token rotation, retry có giới hạn, 403 không refresh, xóa phiên, DTO hồ sơ, date-only, timestamp Queue, phân trang, tài khoản chưa có hồ sơ, response đến muộn sau logout, xóa route riêng tư, giữ form khi xung đột và bố cục điện thoại rộng 320px.

Ảnh khởi động kiểm tra ở `build/login-api-check.png` là artifact local, thuộc thư mục build bị Git bỏ qua. Máy ảo headless do phiên kiểm thử tạo đã được tắt sau khi kiểm tra.

### Giới hạn hiện tại và công việc tiếp theo

- Chưa đăng nhập thành công bằng tài khoản PATIENT thật để xác nhận đầy đủ hồ sơ, lịch khám có dữ liệu và hành trình đã tiếp nhận trên stack đang chạy. Không tạo/sửa hồ sơ, lịch khám hoặc payment trong database backend trong lần triển khai này.
- PATIENT chưa có quyền đọc hóa đơn: giữ tab, thẻ và màn hình chi tiết/thanh toán dưới dạng xem trước; không dùng token nhân viên hoặc gọi endpoint ghi nhận payment để vượt giới hạn.
- PATIENT chưa có quyền hủy/đổi lịch: giữ nút và form nháp, khóa xác nhận; hướng dẫn liên hệ phòng khám. Backend cần thống nhất chính sách và kiểm tra ownership trước khi bật.
- Notification chưa có REST inbox dành cho app: giữ nút, menu và màn hình thông báo với mẫu bố cục có nhãn xem trước; chưa có badge giả hoặc thao tác đánh dấu đã đọc thật. Còn thiếu read state, device token và xác nhận delivery push thực tế.
- Queue hiển thị vé của chính bệnh nhân; các khối thống kê còn thiếu được giữ với giá trị “—”. Backend còn cần siết quyền ở các route không phải self trước khi public và bổ sung thống kê đã ẩn danh nếu cần số người phía trước/thời gian chờ.
- Chưa triển khai UI đặt lịch mới qua slot hold, SSE, mobile push, checkout VNPay hoặc deep link reset-password/payment. Gửi yêu cầu quên mật khẩu thành công không chứng minh email đã được giao; cần SMTP/reset URL phía server.
- iOS cần macOS/Xcode để xác nhận build, Keychain và kết nối thực tế. Production cần domain/TLS, ký app và dữ liệu kiểm thử phù hợp.

### Điều chỉnh giao diện theo ảnh phản hồi

- Bộ lọc trạng thái lịch khám dùng tông xanh: mục được chọn có nền xanh đậm, chữ/dấu chọn trắng; mục còn lại có nền xanh nhạt, chữ và viền xanh.
- Đưa dòng “Cập nhật lúc…” vào bên trong card hàng đợi, áp dụng chung cho Tổng quan và Hàng đợi, gồm trạng thái chưa có lượt khám, đang chuẩn bị vé và vé đang hiển thị. Khi lỗi tải lại, giữ thời gian của dữ liệu cũ bên trong card tương ứng.
- Sau thay đổi: 5/5 kiểm thử giao diện hiện có đạt; không thêm kiểm thử mới cho thay đổi màu sắc/bố cục này.

### Khôi phục component và giữ placeholder theo yêu cầu người dùng

Yêu cầu hiện hành: giữ các component của bản trước khi nối backend. Không xóa/ẩn component chỉ vì chưa có API tương ứng. Phần chưa nối phải giữ bố cục/đường điều hướng và ghi rõ công việc còn thiếu để tiếp tục phát triển backend.

Đã đối chiếu source trước tích hợp trong Git và khôi phục:

- Tab Hóa đơn ở vị trí thứ tư; Cá nhân trở về vị trí thứ năm. Trang Tổng quan có lại khối “Hóa đơn cần thanh toán”, thẻ hóa đơn và liên kết xem tất cả.
- `InvoicesScreen`, `InvoiceTile`, `InvoiceDetailScreen`, `PaymentScreen`, `PaymentResultScreen`: giữ bộ lọc, tổng công nợ, dòng chi phí, phương thức thanh toán, bố cục kết quả thành công/chưa hoàn tất và các nút điều hướng. Số tiền, mã hóa đơn, thời hạn và mã giao dịch chưa có dữ liệu đều là “—”.
- Biểu tượng thông báo tại Tổng quan/Lịch khám/Hàng đợi/Hóa đơn/Cá nhân, menu thông báo trong Cá nhân và `NotificationsScreen`. Các thẻ mẫu có nhãn xem trước, chưa phải thông báo thật; nút đánh dấu tất cả đã đọc được giữ nhưng khóa.
- Nút “Đổi lịch khám”/“Hủy lịch khám” và form tương ứng. Có thể nhập lý do, chọn ngày/giờ nháp; nút xác nhận được khóa. Ngày/giờ nháp chưa phải slot đã được giữ hoặc xác nhận.
- Thẻ màu xanh ở đầu chi tiết lịch, khối “Chuẩn bị trước buổi khám” và dòng chuyên khoa. Hướng dẫn/chuyên khoa còn thiếu hiển thị placeholder.
- `QueueCard` có lại các vùng đang phục vụ, số của bạn, tiến độ, số người phía trước, thời gian chờ và nút theo dõi; giữ dòng “Cập nhật lúc…” bên trong card. Chỉ số của bệnh nhân dùng `ticket.ordinal` khi API trả; không suy ra số người chờ từ ordinal.
- Khối “Theo dõi theo lịch khám”, timeline “Hành trình lượt khám” và hướng dẫn hàng đợi. Timeline chỉ tô trạng thái đã biết từ lịch/vé/hành trình thật; dữ liệu chưa biết giữ trung tính.
- Khối “Hoàn thiện hồ sơ”, menu Thông tin cá nhân/Thông báo/Đăng xuất; trạng thái hoàn thiện lấy từ `profileStatus`. Không khôi phục cách tính phần trăm hard-code của prototype.
- Trường họ tên ở đăng ký, tagline thương hiệu ở đăng nhập và trường email chỉ đọc trong chỉnh sửa hồ sơ. Họ tên đăng ký giữ tạm theo email trong bộ nhớ rồi điền vào form hồ sơ; Auth register vẫn chỉ gửi email/password. Họ tên được lưu thật qua PUT hồ sơ, không thêm trường ngoài DTO Auth.

Các file chính cho phần khôi phục:

- [lib/placeholder_screens.dart](lib/placeholder_screens.dart): các component hóa đơn, thanh toán, thông báo, biểu mẫu hủy/đổi lịch và nhãn xem trước. Module này không gọi API hoặc sửa `AppStore`.
- [lib/queue_widgets.dart](lib/queue_widgets.dart): QueueCard, timeline/hướng dẫn và khối hoàn thiện hồ sơ; dữ liệu thiếu có placeholder.
- [lib/main.dart](lib/main.dart), [lib/tab_screens.dart](lib/tab_screens.dart), [lib/flow_screens.dart](lib/flow_screens.dart): nối lại điều hướng và vị trí component; tiếp tục dùng API thật ở các phần đã hỗ trợ.

#### Bảng công việc backend và điểm nối frontend

Các tên trường/route được đánh dấu **đề xuất** chưa phải contract hiện có; cần agent backend xác nhận rồi cập nhật repository/adapter.

| Component / vị trí | Trạng thái frontend hiện tại | Backend cần bổ sung hoặc thống nhất | Điểm nối khi backend sẵn sàng |
| --- | --- | --- | --- |
| Tổng công nợ, bộ lọc hóa đơn, InvoiceTile/InvoiceDetailScreen | Placeholder, không truy vấn hóa đơn bằng quyền nhân viên | Cấp PATIENT quyền list/detail có ownership, resolve Patient từ JWT; tổng chưa trả/số lượng chưa trả phải là dữ liệu thật. Có thể mở self API hoặc bổ sung quyền an toàn ở `/api/billing/invoices` và `/{id}` hiện có. Giữ đủ enum OPEN/PAYMENT_PENDING_VERIFICATION/PAID/CREDIT_APPROVED/OUTSTANDING/CANCELLED. | Thêm BillingRepository/model/pagination, thay InvoicePlaceholder bằng dữ liệu server; gắn lại Tổng quan và tab Hóa đơn. |
| Chọn phương thức và xác nhận thanh toán | Giữ ba lựa chọn thẻ/chuyển khoản/ví để xem trước; xác nhận khóa | Contract PATIENT checkout, phương thức thực sự được hỗ trợ, attempt/status, ownership, idempotency và return/deep link native. Backend hiện có CASH/MANUAL_BANK_TRANSFER/VNPAY cho nhân viên; chưa bảo đảm các phương thức thẻ/ví trong thiết kế đã có provider. | PaymentScreen lấy phương thức khả dụng từ contract/cấu hình thật, mở checkout; không nối nút này vào endpoint ghi nhận tiền mặt/chuyển khoản dành cho nhân viên. |
| Kết quả thanh toán thành công/chưa hoàn tất | Hai bố cục mở qua “Xem trước kết quả”; không đổi số dư hoặc tạo transaction | API xác minh/truy vấn attempt sau callback/IPN có chữ ký, phân biệt pending/verified/rejected; mobile return không tự chứng minh đã trả tiền. | Chuyển PaymentResultScreen từ preview sang trạng thái do server xác nhận, refetch hóa đơn sau thanh toán. |
| NotificationsScreen, badge, đọc/đọc tất cả, liên kết đích | Thẻ mẫu có nhãn xem trước, không có unread count giả; đọc tất cả khóa | REST inbox theo JWT có pagination, notification ID/type/time/target ID/readAt; unread count và mutation đọc/đọc tất cả; device-token registration và FCM/APNs nếu cần push. Hiện chưa có REST route qua gateway. | Thêm NotificationRepository, thay template bằng inbox thật, nối badge và điều hướng đúng entity từ target ID. |
| Hủy lịch | Form nháp và nút xác nhận khóa | Quyền PATIENT có ownership tại `POST /api/appointment/appointments/{id}/cancel`, thời hạn/trạng thái hợp lệ, phí/hoàn tiền, reason/expectedVersion và quy tắc idempotency. | Thay nút khóa bằng request có xác nhận; 409 tải lại, chỉ cập nhật UI sau thành công server. |
| Đổi lịch | Date/time picker chỉ tạo bản nháp; chưa giữ slot | Quyền PATIENT ở `/{id}/reschedule`, chính sách như hủy lịch. GET bookable-slots/POST slot-holds đã có nhưng vẫn cần contract reschedule PATIENT, hold expiry, expectedVersion và hành vi retry/idempotency rõ ràng. | Đổi chọn giờ tự do thành chọn slot thật → giữ slot → gửi newHoldId → tải lại lịch; nhả hold khi bỏ thao tác. |
| Thống kê QueueCard | Đang phục vụ/số người phía trước/thời gian chờ/tiến độ là “—”; thanh tiến độ trung tính, không dùng 0% giả | Self stats đã ẩn danh và giới hạn ownership. **Đề xuất** bổ sung currentServingOrdinal/peopleAhead/estimatedWaitMinutes/progressPercent nullable vào self response hoặc endpoint self riêng; thống nhất phạm vi phòng/công đoạn và thời điểm tính. | Bổ sung model/repository Queue theo contract mới, thay từng ô placeholder; không đọc danh sách toàn phòng để tự tính. |
| Theo dõi lịch/timeline hàng đợi | Dùng appointmentId để đối chiếu danh sách lịch đã tải và state của ticket/journey; thiếu thông tin thì trung tính | Nếu cần timeline đầy đủ, cung cấp mốc tiếp nhận/gọi/bắt đầu/kết thúc hoặc lịch sử state có timestamp của chính bệnh nhân. Nên có snapshot lịch liên quan trong self journey hoặc xác nhận cách lấy chi tiết theo appointmentId. | Mở rộng QueueJourney/QueueTicket và mapping timeline; không đánh dấu đã check-in/hoàn tất khi chưa có dữ liệu chứng minh. |
| Chuẩn bị trước buổi khám | Giữ card hướng dẫn, nội dung chờ phòng khám cập nhật | Chưa có preparation trong contract lịch. **Đề xuất** preparationInstructions ở service/appointment snapshot, hoặc xác nhận endpoint hướng dẫn hiện có. | Thêm trường nullable vào model Appointment/adapter, thay nội dung placeholder. |
| Chuyên khoa trong chi tiết lịch | Dòng chuyên khoa là “—” | Appointment có specialtyId; Doctor public profile có danh sách specialties. Có thể bổ sung mapper phía Flutter theo ID, hoặc backend trả specialtyName trong snapshot/aggregation để tránh thiếu tên khi bác sĩ không ACTIVE. | Bổ sung mapping ID → tên từ nguồn được xác nhận; giữ fallback khi không có. |
| Hoàn thiện hồ sơ / họ tên đăng ký / email chỉ đọc | Đã dùng profileStatus thật; họ tên điền trước ở onboarding rồi PUT; email lấy từ Auth | Không cần thêm API để giữ các component này. Nếu muốn phần trăm chi tiết, cần định nghĩa tiêu chí/contract rõ ràng; đổi email tài khoản là luồng riêng chưa có trong form hiện tại. | Giữ Auth và Patient tách ID/DTO; không thêm name/email vào DTO hồ sơ/Auth sai contract. |

Quy tắc placeholder: vẫn mở được các màn hình để xem bố cục; mọi ô chưa biết dùng “—” hoặc lời nhắc chờ cập nhật. Xác nhận hủy/đổi/thanh toán và đánh dấu đã đọc chưa khả dụng được khóa. Xem trước kết quả thanh toán không tạo API request, transaction, công nợ hoặc thay đổi lịch khám. Giữ các chỉnh sửa màu xanh của bộ lọc và vị trí thời gian cập nhật trong card.

Kiểm thử bổ sung ở [test/placeholder_test.dart](test/placeholder_test.dart) kiểm tra điều hướng được khôi phục, giữ thời gian cập nhật trong QueueCard, khóa xác nhận và bảo đảm preview không gọi Billing/Notification/Appointment mutation hay thay đổi dữ liệu thật.

Kết quả sau khôi phục: `dart analyze` không có vấn đề; `flutter test` đạt 19/19 (11 API/state và 8 widget); `flutter build apk --debug` thành công. Đã kiểm tra bố cục 320px, chuyển từ Hóa đơn → Chi tiết → Thanh toán → Xem trước kết quả → Về hóa đơn, thông báo mẫu và form nháp hủy/đổi. Chưa kiểm tra lại các màn hình khôi phục bằng dữ liệu bệnh nhân thực trên thiết bị ở đợt này; các placeholder không tạo request nghiệp vụ mới tới server.

## Lịch sử prototype: vấn đề phát hiện và cách xử lý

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

## Giới hạn kiểm chứng của bản prototype trước 07/11/2026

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

## Lịch sử thay đổi prototype theo phản hồi

- Đã bỏ toàn bộ mục `Truy cập nhanh` khỏi màn hình Tổng quan theo ảnh người dùng đánh dấu. Điều hướng đến Lịch khám, Hàng đợi và Hóa đơn vẫn có ở thanh tab dưới.
- Kiểm tra sau thay đổi: `flutter analyze` không có lỗi; `flutter build apk --debug` thành công. Gradle có cảnh báo Android SDK XML phiên bản 4 trong khi một công cụ dòng lệnh chỉ hiểu đến phiên bản 3; cảnh báo chưa ảnh hưởng tới bản build.
- Hot reload khi attach vào app đang chạy báo nạp 0 thư viện, nên đã cài lại APK mới trên máy ảo. Đăng nhập demo và xác nhận bằng ảnh `docs/previews/home-no-quick-access-android.png` rằng màn hình Tổng quan kết thúc sau thẻ hóa đơn.
- Theo phản hồi tiếp theo, đã bỏ ghi chú demo và các chữ báo chưa có tính năng trên màn hình đăng nhập; `Quên mật khẩu?` và `Đăng ký` được hiển thị xanh, đậm và mở biểu mẫu mô phỏng. Các hàng menu chưa có tính năng trong trang Cá nhân được ẩn.
- Trong lúc kiểm tra, `flutter analyze` báo một nhắc nhở về dấu ngoặc của câu lệnh `if`; đã sửa và kiểm tra lại không còn lỗi. Bài kiểm thử mới ban đầu chọn sai danh sách cuộn trên màn hình đăng nhập; đã chỉ định đúng danh sách và chạy lại thành công.
- Kiểm tra sau chỉnh sửa: `flutter analyze` không có lỗi, 6/6 bài `flutter test` đạt, `flutter build apk --debug` thành công. Gradle in cảnh báo Java native access từ thư viện của Gradle; cảnh báo không ảnh hưởng bản APK.
- Đã cài APK mới trên Android Emulator, mở lại màn hình đăng nhập và xác nhận trực quan: không còn chữ `Sắp ra mắt` hoặc ghi chú demo; hai liên kết màu xanh, chữ đậm. Ảnh: `docs/previews/login-links-android.png`.
- Theo ảnh phản hồi, đã kéo hai liên kết trên trang đăng nhập lên bằng cách giảm khoảng trống sau nút đăng nhập từ 18 xuống 8 và khoảng trống giữa hai liên kết từ 42 xuống 32. Đã đối chiếu ảnh máy ảo tại `docs/previews/login-links-raised-android.png`; `flutter analyze`, 6/6 bài test và build APK debug đều đạt. Không phát sinh lỗi mới.

### Đồng ý sử dụng dữ liệu trong lịch hẹn có hỗ trợ dự đoán sinh non

- Màn hình xác nhận đặt lịch đọc cấu hình của dịch vụ và chỉ hiển thị lựa chọn đồng ý khi dịch vụ bật hỗ trợ. Lựa chọn mặc định chưa tích và không cản trở việc đặt khám.
- Yêu cầu đặt lịch gửi sự đồng ý khi thai phụ chủ động tích. Lựa chọn được giữ trong các lần thử lại của cùng yêu cầu và được xóa khi đổi dịch vụ.
- Kiểm tra đã chạy thành công với `flutter analyze` và 27 kiểm thử đặt lịch, tích hợp API.
