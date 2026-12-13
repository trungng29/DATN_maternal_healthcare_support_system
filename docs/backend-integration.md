# Ghi chú tích hợp backend · 07/11/2026

> Cập nhật 29/11/2026: phần dưới là ghi chú lịch sử. Backend hiện đã có Billing PATIENT ownership và REST inbox thông báo; các phần này đã nối thật trong app. Inventory/source/status mới nhất xem [API_INTEGRATION_REPORT.md](API_INTEGRATION_REPORT.md); push device API/worker mới xem [PUSH_NOTIFICATION_SETUP.md](PUSH_NOTIFICATION_SETUP.md).

Nguồn đối chiếu: `docs/integration/flutter-mobile-api-contract.md` ở repo NestJS người dùng cung cấp. Base URL là gateway origin, mặc định Android debug `http://10.0.2.2:8080`.

## Endpoint app sử dụng

| Method | Path | Response |
|---|---|---|
| POST | `/auth/login` | Token/user top level |
| GET | `/auth/me` | `{user}` |
| POST | `/auth/register` | `{user}`; login riêng sau đó |
| POST | `/auth/forgot-password` | 202 message |
| POST | `/auth/refresh` | Cặp token mới/user top level |
| POST | `/auth/logout` | 204 không body |
| GET | `/api/patients/me` | `{data: Patient}` |
| PUT | `/api/patients/me` | `{data: Patient}`; tạo 201, sửa 200 |
| GET | `/api/appointment/appointments` | `{items,nextPageToken}`; query `limit,status,cursor,from` |
| GET | `/api/appointment/appointments/{id}` | Appointment trực tiếp |
| GET | `/api/doctors/{id}` | Hồ sơ công khai; chỉ bổ sung tên bác sĩ |
| GET | `/api/queue/me/journeys/active` | `{data: Journey,id}` |

## Quy tắc dữ liệu

- Auth user ID và Patient ID riêng biệt. Request self không gửi patientId từ client.
- Profile PUT gửi fullName, dateOfBirth, phoneNumber, nationalId, address và version khi sửa. Giữ nationalId hiện tại trong form để không vô tình xóa khi sửa trường khác. Không persist hồ sơ vào storage.
- Date-only dùng `YYYY-MM-DD`; lịch khám nhận ISO timezone và đổi sang local để hiển thị.
- Queue timestamp có `{seconds: string, nanos: int}`; Queue version giữ string, Patient/Appointment version giữ int.
- Tiền VND `*Minor` giữ nguyên số nguyên, không chia 100. Chi phí trong lịch chỉ là dự kiến.
- Enum mới có nhãn dự phòng. Không suy ra quyền hủy từ trạng thái lịch.
- Chỉ 404 có mã đúng mới coi là chưa có hồ sơ/journey. Không coi sai route là danh sách rỗng.
- 401 API riêng tư refresh/retry một lần; 401 refresh xóa phiên. 403 không refresh. 409 hồ sơ giữ draft và yêu cầu tải lại có xác nhận. 429/5xx hiển thị lỗi với hành động thử lại.

## Các hạng mục backend tiếp theo

1. Billing self theo JWT và ownership; list/detail chỉ trả hóa đơn thuộc bệnh nhân.
2. Chính sách PATIENT tự hủy/đổi lịch: thời hạn, trạng thái, phí/hoàn tiền và idempotency.
3. Siết ownership/role ở route Queue không phải self trước khi public; nếu cần thêm số người phía trước thì trả thống kê đã ẩn danh ở self endpoint.
4. Notification inbox/read state/device registration và delivery FCM/APNs thực sự.
5. Checkout native, return/deep link và xác minh kết quả server cho VNPay.
6. Đồng bộ OpenAPI với implementation; payload Doctor/Queue còn cần kiểm tra với bản server deploy thực tế.

Flutter hiện chỉ dùng các endpoint được phép cho PATIENT. Chưa có booking UI, SSE hoặc mobile deep link reset-password/payment.

Theo yêu cầu giữ component, tab Hóa đơn và các màn hình thanh toán/kết quả, thông báo, form hủy/đổi lịch và vùng thống kê hàng đợi đã được khôi phục dưới dạng placeholder. Các màn hình này không thêm request đến backend. Khi backend sẵn sàng, thay adapter/dữ liệu theo bảng component → backend → điểm nối trong `IMPLEMENTATION_LOG.md`; giữ quyền PATIENT và ownership của dữ liệu. Những số liệu chưa biết hiển thị “—”, các nút xác nhận chưa được hỗ trợ bị khóa.
