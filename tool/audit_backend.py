"""Inventory HTTP controllers from the actual backend; do not infer APIs from mockups."""
from pathlib import Path
import re, json, argparse, collections

parser=argparse.ArgumentParser()
parser.add_argument('--server',default=r'C:\Users\TRUNGNG\Documents\DATN_maternal_healthcare_support_system')
args=parser.parse_args()
server=Path(args.server)
root=Path(__file__).resolve().parents[1]
prefixes={'appointment-service':('/api/appointment',''), 'billing-service':('/api/billing',''),
 'queue-service':('/api/queue',''), 'notification-service':('/api/notifications','notifications'),
 'patient-service':('/api/patients','patients'), 'doctor-service':('/api/doctors','doctors'),
 'auth-service':('',''), 'medical-record-service':('/api/medical-records',''),
 'document-service':('/api/documents',''), 'prescription-service':('/api/prescriptions',''),
 'treatment-plan-service':('/api/treatment-plans',''), 'consultation-service':('/api/consultations','consultations'),
 'reporting-service':('/api/reports',''), 'audit-log-service':('/api/audit-logs',''),
 'service-catalog-service':('/api/catalog',''), 'sample-service':('/api/sample-service','')}
existing={('POST','/auth/login'),('GET','/auth/me'),('POST','/auth/refresh'),('POST','/auth/logout'),
 ('POST','/auth/register'),('POST','/auth/forgot-password'),('GET','/api/patients/me'),('PUT','/api/patients/me'),
 ('GET','/api/appointment/appointments'),('GET','/api/appointment/appointments/:id'),
 ('GET','/api/doctors/:doctorId'),('GET','/api/queue/me/journeys/active')}
booking={('GET','/api/catalog/services'),('GET','/api/catalog/services/:serviceId/estimate'),
 ('GET','/api/doctors'),('GET','/api/doctors/specialties'),
 ('GET','/api/appointment/bookable-slots'),('POST','/api/appointment/slot-holds'),
 ('DELETE','/api/appointment/slot-holds/:holdId'),('POST','/api/appointment/appointments')}
integrated=booking | {('GET','/api/patients/me/avatar'),('GET','/api/billing/invoices'),('GET','/api/billing/invoices/:id'),
 ('GET','/api/notifications/in-app'),('GET','/api/notifications/in-app/unread-count'),
 ('POST','/api/notifications/in-app/read-all'),('POST','/api/notifications/in-app/:id/read'),
 ('GET','/api/notifications/in-app/stream')}
partial={('PUT','/api/notifications/devices/:installationId'),('DELETE','/api/notifications/devices/:installationId')}
blocked={('POST','/api/appointment/appointments/:id/cancel'),('POST','/api/appointment/appointments/:id/reschedule'),
 ('POST','/api/billing/invoices/:id/vnpay-attempts')}
deferred_paths={'/auth/reset-password','/auth/change-password','/auth/email-verification',
 '/api/patients/me/avatar','/api/appointment/bookable-slots','/api/appointment/slot-holds',
 '/api/appointment/slot-holds/:holdId','/api/appointment/appointments'}
rows=[]
for file in sorted((server/'services/apps').rglob('*controller.ts')):
    text=file.read_text(encoding='utf-8-sig')
    controller=re.search(r'@Controller\(\s*(?:[\'\"]([^\'\"]*)[\'\"])?\s*\)',text)
    if not controller: continue
    base=controller.group(1) or ''
    service=file.relative_to(server/'services/apps').parts[0]
    routeEntries=[]
    for declaration in re.finditer(r'@(Get|Post|Put|Patch|Delete|Options|Head|All)\(([^)]*)\)',text):
        aliases=re.findall(r'[\'\"]([^\'\"]*)[\'\"]',declaration.group(2)) or ['']
        routeEntries.extend((declaration,alias) for alias in aliases)
    for match, alias in routeEntries:
        method=match.group(1).upper()
        local='/'+ '/'.join(part.strip('/') for part in [base,alias] if part.strip('/'))
        external,upstream=prefixes.get(service,('',''))
        if service=='receptionist-service':
            external,upstream=('/api/receptionists','receptionists') if local.startswith('/receptionists') else ('/api/reception','reception')
        if upstream and not (local=='/'+upstream or local.startswith('/'+upstream+'/')):
            endpoint=f'DIRECT:{service}{local}'
        else:
            rest=local[len('/'+upstream):] if upstream else local
            endpoint=external+rest
        if local.startswith('/internal') or '/internal/' in local: endpoint=f'INTERNAL:{service}{local}'
        # Kong document-content route preserves this full path (strip_path=false).
        if service=='document-service' and local.startswith('/api/documents/') and ('/content' in local): endpoint=local
        key=(method,endpoint)
        status='NOT_APPLICABLE';screen='—';note='Route quản trị/nhân viên hoặc hạ tầng; không gọi bằng app PATIENT.'
        if key in existing: status='EXISTING_WORKING'; screen='Auth/Hồ sơ/Lịch khám/Hàng đợi';note='Giữ logic hiện có; baseline 19 tests đạt, chưa xác nhận lại server sống ở phiên này.'
        elif key==('GET','/api/notifications/in-app/stream'): status='INTEGRATED';screen='Các tab/chi tiết';note='SSE Bearer auth/refresh/reconnect, debounce, lifecycle; invalidation tải lại API, polling 15 giây dự phòng; không thay thế push background.'
        elif key in booking: status='INTEGRATED';screen='Lịch khám → Đặt lịch khám';note='Luồng theo PatientBookingPage website; catalog/specialty/doctor/slot/estimate, hold + ONLINE booking, stable Idempotency-Key, release; tests fixture, chưa tự tạo lịch trên tài khoản thật.'
        elif key==('GET','/api/patients/me/avatar'):status='INTEGRATED';screen='Tổng quan/Cá nhân';note='Đọc WebP private bằng Bearer auth/refresh, memory image và initials fallback; cùng endpoint website; tự refresh theo tab/lifecycle, xóa khi đổi phiên. Upload/delete vẫn chưa có UI.'
        elif key in integrated: status='INTEGRATED';screen='Hóa đơn/Thông báo';note='Source + adapter + ViewModel/UI + test; cần xác nhận stack deploy thật.'
        elif key in partial: status='PARTIALLY_INTEGRATED';screen='Push lifecycle';note='Code Flutter/backend và tests có; chưa Firebase/ADC/APNs/migration runtime.'
        elif key in blocked: status='BLOCKED_BY_BACKEND';screen='Hủy/Đổi lịch/Thanh toán';note='Service vẫn staff-only; giữ component xem trước, không đổi contract nghiệp vụ.'
        elif endpoint in deferred_paths or '/emergency-contacts' in endpoint or 'email-verification' in endpoint:
            status='MISSING_FRONTEND';screen='Xem bảng màn hình thiếu';note='Chưa có UI thiết kế phù hợp; không thêm màn hình tùy ý.'
        elif method=='GET' and endpoint.endswith(('/me/events','/me/stream','/in-app/stream')):
            status='PARTIALLY_INTEGRATED';screen='Cập nhật khi mở app';note='Polling/refresh hiện có; chưa mở SSE client, push độc lập qua FCM.'
        elif service in ['consultation-service','medical-record-service','document-service','prescription-service','treatment-plan-service'] and not endpoint.startswith('INTERNAL:'):
            status='MISSING_FRONTEND';screen='Tư vấn/Hồ sơ y tế/Kết quả/Đơn thuốc';note='Không có view/mockup mobile; một số mutation chỉ dành nhân viên.'
        elif 'assistant-context' in endpoint:status='MISSING_FRONTEND';screen='Trợ lý';note='Chưa có màn hình trợ lý mobile.'
        rows.append(dict(feature=service,method=method,endpoint=endpoint,local=local,screen=screen,status=status,note=note,
            source=str(file.relative_to(server)).replace('\\','/'),line=text.count('\n',0,match.start())+1))
# Python worker HTTP is internal, not a mobile API. Expand aliases explicitly.
pythonWorker=server/'prediction-model/api/main.py'
if pythonWorker.exists():
    text=pythonWorker.read_text(encoding='utf-8-sig')
    for match in re.finditer(r'@app\.(get|post|put|patch|delete)\([\'\"]([^\'\"]+)[\'\"]',text):
        rows.append(dict(feature='prediction-worker',method=match.group(1).upper(),endpoint='INTERNAL:prediction-worker'+match.group(2),local=match.group(2),screen='—',status='NOT_APPLICABLE',note='Worker nội bộ có shared-token; không gửi secret vào mobile.',source='prediction-model/api/main.py',line=text.count('\n',0,match.start())+1))
unique={}
for row in rows:
    unique.setdefault((row['feature'],row['method'],row['endpoint']),row)
rows=list(unique.values())
counts=collections.Counter(row['status'] for row in rows)
data={'date':'2026-11-29','scope':'Nest HTTP routes with expanded aliases and Python prediction worker; internal routes labelled; gRPC excluded',
 'count':len(rows),'counts':dict(counts),'rows':rows}
out=root/'docs/backend-api-inventory.json';out.parent.mkdir(exist_ok=True)
out.write_text(json.dumps(data,ensure_ascii=False,indent=2),encoding='utf-8')
lines=['# Báo cáo tích hợp API · 29/11/2026','',
 'Nguồn: HTTP controller, DTO, service, presenter và `docs/api-specs/kong.yml` trong repo NestJS hiện có. Contract 07/11 chỉ là tài liệu lịch sử. Không tính gRPC hoặc SSE event thành một REST endpoint mới. Các dòng DIRECT/INTERNAL không phải URL mobile qua gateway.', '',
 '## Phạm vi và số lượng','', f'- Tổng HTTP method + path phát hiện: **{len(rows)}** (mở rộng alias route của Nest, thêm HTTP Python prediction worker; bao gồm health, nội bộ và nhân viên).',
 '- Các alias của cùng handler được liệt kê riêng để không bỏ sót URL. Gateway assistant có upstream ngoài repo, chỉ biết prefix `/api/assistant`, chưa có source để kiểm kê method/path; ghi nhận là giới hạn kiểm kê, không bịa endpoint.']
for key in ['EXISTING_WORKING','INTEGRATED','PARTIALLY_INTEGRATED','MISSING_FRONTEND','BLOCKED_BY_BACKEND','NOT_APPLICABLE','REQUIRES_VERIFICATION']:
    lines.append(f'- `{key}`: **{counts[key]}**.')
lines+=['','EXISTING_WORKING nghĩa là logic đã tồn tại và baseline tự động đạt; không phải xác nhận production. INTEGRATED là đã nối source/model/repository/ViewModel/UI và tests; phạm vi runtime xem báo cáo kiểm chứng. PARTIALLY_INTEGRATED gồm push cần cấu hình ngoài và các stream ngoài inbox chưa mở client. Tổng bị chặn/hoãn bao gồm BLOCKED_BY_BACKEND + MISSING_FRONTEND; NOT_APPLICABLE không thuộc app bệnh nhân.', '',
 '## Thay đổi hiện tại','',
 '- Avatar: GET `/api/patients/me/avatar` trả WebP private riêng, không nằm trong JSON hồ sơ. Dùng cùng endpoint website với Bearer auth/refresh, bytes trong bộ nhớ, widget chung Tổng quan/Cá nhân, tự cập nhật theo tab/lifecycle. 404 dùng initials; lỗi mạng giữ ảnh trước; xóa bytes/cache khi đổi phiên. Chưa thêm UI upload/xóa ảnh.',
 '- Thời khóa biểu dùng GET `/api/appointment/appointments` hiện có: from là thứ Hai 00:00 UTC+7, to trước thứ Hai kế tiếp 1 ms, limit=100 và duyệt đủ cursor/status. Backend lọc theo startAt, owner từ JWT, không gửi patientId; calendar độc lập với trang/cursor danh sách. Không thêm endpoint/quyền/backend cho lịch tuần.',
 '- Đọc hóa đơn PATIENT hiện có ownership ở Billing service: đã nối list/detail, tất cả enum, cursor, chi phí dòng, summary tính sau khi tải đủ trang.',
 '- Notification REST inbox đã có: nối list, unread count, đọc từng thông báo/đọc tất cả, navigation theo resource ID.',
 '- Nối GET `/api/notifications/in-app/stream`: server invalidation qua SSE, đóng/mở theo lifecycle, reconcile sau reconnect; các màn hình hiện hữu tự cập nhật và có polling 15 giây dự phòng.',
 '- Sub-tab đặt lịch theo website: nối 8 endpoint catalog/doctors/specialties/estimate/slots/hold/create/release; đọc giá theo resolver backend và giữ key/body khi retry.',
 '- Thêm mới tối thiểu PUT/DELETE `/api/notifications/devices/{installationId}` trong backend theo yêu cầu push. Đây là contract mới có source/controller/tests, không giả định là API cũ.',
 '- Hủy/đổi lịch và tạo VNPay attempt vẫn staff-only; giữ preview. Không gọi endpoint ghi nhận tiền mặt/chuyển khoản từ app bệnh nhân.',
 '- Tên bác sĩ/chuyên khoa dùng Doctor public response; ngày giờ/tiền/version giữ quy ước hiện có.',
 '- Snapshot source frontend chưa commit trước thay đổi lưu trong `build/baseline-20261129` (local, Git ignored). Backend có thay đổi người dùng trước phiên; không reset chúng.', '',
 '## Inventory đầy đủ','', '| Feature | HTTP Method | Endpoint | Frontend Screen | Integration Status | Notes |','|---|---|---|---|---|---|']
for row in rows:
    lines.append(f"| {row['feature']} | {row['method']} | `{row['endpoint']}` | {row['screen']} | {row['status']} | {row['note']} Source: `{row['source']}:{row['line']}` |")
(root/'docs/API_INTEGRATION_REPORT.md').write_text('\n'.join(lines)+'\n',encoding='utf-8')
print(json.dumps({'total':len(rows),'counts':dict(counts)},ensure_ascii=False))
