# Maternal Healthcare Support System

Hệ thống hỗ trợ chăm sóc sức khỏe thai phụ theo kiến trúc microservice: React/Vite, Kong API Gateway, NestJS services, PostgreSQL theo bounded context, RabbitMQ và Prisma.

> **Nguồn lệnh duy nhất:** mọi hướng dẫn config, chuẩn bị môi trường và chạy server nằm trong file này. Các tài liệu khác chỉ mô tả kiến trúc, contract hoặc troubleshooting.

## 1. Yêu cầu

- Docker Desktop và Docker Compose v2.
- Node.js 22+ và npm.
- PowerShell trên Windows.
- Git.

Kiểm tra:

```powershell
docker version
docker compose version
node --version
npm --version
git --version
```

## 2. Cấu hình và chạy lần đầu

Đứng tại thư mục gốc repository. Chỉ thực hiện phần này khi clone project lần đầu, khi chưa có `.env`, hoặc khi muốn tạo lại local configuration.

### 2.1. Cấu hình lần đầu và chạy toàn bộ bằng Docker

Lệnh khuyến nghị cho máy development mới:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\setup.ps1 -Mode Docker
```

Script sẽ:

1. Tạo `.env` từ `.env.example` trong bản clone nhánh `mvp`.
2. Sinh RSA keys và local secrets trong `scripts/keys/`.
3. Validate Docker Compose.
4. Build image và khởi động toàn bộ stack.
5. Chạy các migration service.
6. Trên database development mới, khởi tạo 5 chuyên khoa, 20 dịch vụ, 12 bác sĩ và 4 lễ tân cùng dữ liệu nền bằng `services/seed_system_data.js`. Có thể dùng `-NoSeed` để bỏ qua bước này.

Project Docker là `maternal-healthcare-support-system`. Web chạy ở `http://localhost:3000` và gateway ở `http://localhost:8080`. Sau khi HIS đã seed, làm theo phần **Run the chatbot with DATN on Windows** trong [RAG-chatbot](https://github.com/wgnamlabs/vietnamese-maternal-health-rag/tree/main) để tạo container `qdrant`, đồng bộ danh mục theo UUID của HIS này và chạy API chatbot.

RAG mặc định nghe cổng `8000`. Nếu cổng này đang được dùng, đặt ví dụ `$env:RAG_ASSISTANT_PORT = '18031'` trước khi chạy setup DATN rồi dùng `& $py -m uvicorn web_app:app --host 0.0.0.0 --port 18031` ở bước chạy API trong repo RAG. Sau khi đổi giá trị này trên stack đã tạo, chạy `docker compose up -d --no-deps --force-recreate kong-init` và kiểm tra init thoát mã 0.

Nếu muốn cấu hình nhưng chưa chạy Docker:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\setup.ps1 -Mode PrepareOnly
```

Sau đó có thể khởi động stack bằng lệnh ở [mục 3](#3-chạy-các-lần-sau).

### 2.2. Cấu hình lần đầu theo menu

Nếu muốn chọn Docker, Local hoặc chỉ chuẩn bị config:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\setup.ps1
```

Các lựa chọn:

- `Docker`: build và chạy toàn bộ stack.
- `Local`: chạy PostgreSQL bằng Docker, app NestJS chạy bằng Node trên máy host.
- `PrepareOnly`: chỉ tạo/cập nhật `.env`, key và secret.

### 2.3. Cấu hình lần đầu với Local mode

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\setup.ps1 -Mode Local
```

Lệnh này khởi động các database cần thiết, generate Prisma client, chạy Prisma migrations và dùng cùng seed chính khi các database còn mới. Sau khi hoàn tất, chạy app local theo [mục 6](#6-chạy-app-local-sau-khi-chọn-local).

Không gọi `scripts/setup-local.ps1` trực tiếp trong workflow mới. File này là implementation nội bộ được `setup.ps1` gọi để tương thích.

## 3. Chạy các lần sau

Trên máy đã cấu hình, frontend dùng mã ở nhánh `mvp` trong repository này. Script RAG dùng mã ở `D:\rag-phu-san-chatbot` trên nhánh `main` theo đường dẫn mặc định, khởi động lại API cổng `8000` và dùng collection Qdrant đang có.

```powershell
Set-Location D:\DATN_maternal_healthcare_support_system
.\scripts\start-rag-assistant.ps1 -Restart
docker compose up -d
```

Khi mã frontend thay đổi, dùng `docker compose up -d --build --no-deps frontend` để cập nhật image. Mở `http://localhost:3000` để thử chatbot.

### 3.1. Stack Docker đã được tạo trước đó

Nếu các container đã tồn tại và chỉ đang dừng, dùng:

```powershell
docker compose start
```

Nếu cần bảo đảm các service được tạo/khởi động nhưng **không build lại image**, dùng:

```powershell
docker compose up -d
```

Kiểm tra trạng thái:

```powershell
docker compose ps -a
```

Xem log gateway:

```powershell
docker compose logs -f gateway
```

### 3.2. Khi source code, Dockerfile hoặc dependency thay đổi

Build lại image rồi khởi động:

```powershell
docker compose up -d --build
```

Không cần chạy lại `setup.ps1` chỉ vì muốn start server lần nữa. Không chạy lại migration thủ công nếu Docker Compose đã quản lý migration service.

### 3.3. Dừng và chạy lại hệ thống

Dừng container nhưng giữ volume/database:

```powershell
docker compose down
```

Sau đó chạy lại:

```powershell
docker compose up -d
```

Không dùng `docker compose down -v` trừ khi chủ động xóa toàn bộ dữ liệu local.

## 4. Environment và secrets

- `.env.example` là template được commit.
- `.env` là local-only và bị ignore.
- Key được sinh trong `scripts/keys/` và bị ignore.
- Không commit password, JWT private key, pepper, SMTP credential hoặc database secret.
- Nếu `.env` bị hỏng hoặc lớn bất thường, setup script sẽ lưu bản cũ thành `.env.corrupt.<timestamp>` rồi tạo lại từ `.env.example`.
- Không sửa trực tiếp private key PEM thành nhiều dòng trong `.env`; script tự encode newline thành `\n`.

Sau `PrepareOnly`, cấu hình SMTP trong `.env` cho xác minh email/đặt lại mật khẩu và email thông báo:

```env
AUTH_SMTP_HOST=smtp.example.com
AUTH_SMTP_PORT=587
AUTH_SMTP_SECURE=false
AUTH_SMTP_USER=<smtp-user>
AUTH_SMTP_PASSWORD=<smtp-password>
AUTH_EMAIL_FROM=no-reply@example.com
NOTIFICATION_SMTP_HOST=smtp.example.com
NOTIFICATION_SMTP_PORT=587
NOTIFICATION_SMTP_SECURE=false
NOTIFICATION_SMTP_USER=<smtp-user>
NOTIFICATION_SMTP_PASSWORD=<smtp-password>
NOTIFICATION_EMAIL_FROM=no-reply@example.com
```

Sau khi đổi `.env`, chạy `docker compose up -d --no-deps --force-recreate auth-service notification-service` để hai container nhận cấu hình mới. SMTP host phải truy cập được từ container; không dùng `localhost` cho SMTP chạy ngoài container. Email thông báo lịch hẹn/thanh toán/kết quả chỉ gửi đến tài khoản bệnh nhân đã xác minh email; trạng thái `SENT` nghĩa là SMTP đã nhận thư, không xác nhận thư đã vào hộp thư đến.

## 5. Port mặc định

| Thành phần | Port |
|---|---:|
| Frontend | 3000 |
| Kong proxy | 8080 |
| Kong Admin / Manager | 8001 / 8002 |
| Auth | 5003 |
| Patient | 5004 |
| Doctor | 5005 |
| Receptionist | 5006 |
| Catalog | 5007 |
| Appointment | 5008 |
| Billing | 5009 |
| Medical Record | 5011 |
| Queue | 5012 |
| Document | 5013 |
| Prescription | 5014 |
| Treatment Plan | 5015 |
| Notification | 5016 |
| Audit Log | 5017 |
| Reporting | 5018 |
| Consultation | 5019 |
| RabbitMQ Management | 15672 |

## 6. Chạy app local sau khi chọn `Local`

### Lần đầu sau khi cấu hình Local

Lệnh `setup.ps1 -Mode Local` đã tạo database, generate Prisma client và chạy migration. Mở terminal mới tại thư mục gốc rồi load environment:

```powershell
. .\scripts\load-env.ps1
cd services
```

### Các lần sau

Nếu database container đang dừng, bật lại:

```powershell
docker compose start auth-database doctor-database receptionist-database patient-database
```

Nếu container chưa tồn tại, dùng:

```powershell
docker compose up -d auth-database doctor-database receptionist-database patient-database
```

Không cần chạy lại migration mỗi lần khởi động app. Chỉ chạy lại `setup.ps1 -Mode Local` khi thay đổi cấu hình database, migration hoặc muốn tái tạo local setup.

Trong **mỗi terminal chạy app**, load environment rồi chuyển vào `services`:

```powershell
. .\scripts\load-env.ps1
cd services
```

Các lệnh chạy service:

```powershell
npm.cmd run start:dev -- auth-service
npm.cmd run start:doctor:dev
npm.cmd run start:receptionist:dev
npx nest start patient-service --watch
npm.cmd run start:dev -- sample-service
```

Các service còn lại ưu tiên chạy bằng Docker Compose để bảo đảm đúng dependency, network và gRPC target.

## 7. Kiểm tra, seed và dừng

### Chọn đúng quy trình theo dữ liệu hiện có

- **Database development mới** chạy setup Docker hoặc Local. Cả hai dùng seed chính sau khi migrations đã thành công. Ảnh dịch vụ, bác sĩ và lễ tân dùng 36 URL Cloudinary sẵn có, ảnh chuyên khoa dùng map 5 mã phía frontend.
- **Database đã có dữ liệu** setup bỏ qua seed. Muốn chuyển danh mục, dùng scripts/integrate-reviewed-catalog.cjs trong thư mục services. Xem services/scripts/CATALOG_INTEGRATION.md về backup, dry-run, xác minh giao dịch đang mở và rollback.
- Dữ liệu nội dung y khoa ở DRAFT, phục vụ môi trường demo. Năm dịch vụ mới và MM_PREECLAMPSIA_SCREEN chưa mở đặt. Chạy khởi tạo với dữ liệu mô phỏng và cấu hình development.


```powershell
# Validate compose
docker compose config --quiet

# Trạng thái và log
docker compose ps -a
docker compose logs -f gateway

# Health checks
curl.exe -i http://localhost:8080/health
curl.exe -i http://localhost:3000
curl.exe -i http://localhost:5003/health
curl.exe -i http://localhost:5004/health
curl.exe -i http://localhost:5005/health

# Seed toan dien he thong (seed_system_data.js)
cd services
npm.cmd run seed:system
cd ..

# Dừng, giữ nguyên volume
docker compose down
```

Không dùng `docker compose down -v` nếu chưa chấp nhận xóa toàn bộ dữ liệu local.

Tài khoản demo mặc định dùng password `Demo@123456`:

- Patient: `demo.patient@antam.local`
- Doctor: `demo.doctor@antam.local`
- Receptionist: `demo.receptionist@antam.local`
- Admin: `demo.admin@antam.local`
- Clinic Manager: `clinic.manager@antam.local`

Để chỉ thêm tài khoản Clinic Manager vào Auth DB hiện có, chạy `npm.cmd run seed:clinic-manager` trong thư mục `services`. Seed này không thay đổi các tài khoản khác và có thể chạy lại; mặc định dùng email `clinic.manager@antam.local` và mật khẩu `Demo@123456`. Có thể đặt `CLINIC_MANAGER_SEED_EMAIL`, `CLINIC_MANAGER_SEED_PASSWORD` và `AUTH_DATABASE_URL` trước khi chạy.

## 8. Build và test

```powershell
cd frontend
npm.cmd ci
npm.cmd run test
npm.cmd run build

cd ..\services
npm.cmd ci
npm.cmd run build
npm.cmd test -- --runInBand
cd ..
```

## 9. Makefile shortcuts

Các lệnh Makefile chỉ là shortcut cho flow trong README:

```powershell
make init
make validate
make up-d
make status
make logs
make down
make seed-system
make seed-demo
```

Trên Windows có thể chạy trực tiếp các lệnh PowerShell/Docker ở trên nếu không cài `make`.

## 10. Tài liệu tham khảo

- [Kiến trúc hệ thống](docs/system_design.md)
- [API specifications và Kong config](docs/api-specs/)
- [Service contracts index](docs/service-contracts-index.md)
- [Gateway notes](gateway/readme.md)
- [Tài liệu tích hợp](docs/integration/)

Các file `docs/first-run.md` và `docs/setup-all-environment.md` không còn chứa command setup riêng; hãy quay lại README này để tránh chạy theo hướng dẫn đã lỗi thời.

## 11. Ảnh đại diện bác sĩ, bệnh nhân và lễ tân

Ba cổng gửi ảnh JPG, PNG hoặc WebP tối đa 5 MB lên API. Server kiểm tra nội dung ảnh, xoay theo EXIF, chuyển thành WebP 512 × 512 và lưu vào Docker volume `profile-image-data`. Ảnh bệnh nhân và lễ tân chỉ đọc được bằng tài khoản của chính họ; ảnh bác sĩ có URL công khai để hiển thị trong danh mục. Ảnh bệnh nhân từng lưu trong trình duyệt vẫn hiển thị trên máy cũ cho đến khi người dùng chọn lại ảnh để đưa lên server.

Với chế độ chạy service trực tiếp trên máy, thư mục mặc định trong `.env.example` là `./data/profile-images` tính từ thư mục `services`. Khi triển khai nhiều máy, đặt `PROFILE_IMAGE_STORAGE_BACKEND=s3` và cấu hình bucket, endpoint cùng thông tin truy cập trong `.env`; bucket cần được tạo trước. `PUBLIC_API_BASE_URL` phải trỏ đến địa chỉ gateway mà trình duyệt truy cập được.

Kiểm tra API trên một stack local có thể xóa dữ liệu QA tạm:

```powershell
$env:QA_PROFILE_IMAGE_SMOKE='1'
$env:QA_ADMIN_PASSWORD='<mật khẩu admin local>'
node services/scripts/profile-image-smoke.cjs
```

## 12. Dự đoán sinh non trong cổng bác sĩ

MAII-v1 chạy bằng Python/PyTorch CPU trong `prediction-service`. Quản trị viên bật **Sử dụng dữ liệu cho mô hình dự đoán sinh non** trên dịch vụ. Khi đặt lịch, thai phụ có thể đồng ý hoặc tiếp tục đặt khám mà bỏ trống lựa chọn. Tab **Dự đoán sinh non** xuất hiện trong hồ sơ khi dịch vụ được bật và lịch hẹn có ghi nhận sự đồng ý. Bác sĩ được phân công thực hiện đánh giá trong ca khám đang diễn ra.

Đặt `PREDICTION_INTERNAL_TOKEN` trong `.env` thành một chuỗi ngẫu nhiên dài, dùng chung cho Doctor Service, Medical Record Service và worker. Không đưa token vào biến `VITE_*` hoặc mã trình duyệt. `PREDICTION_WORKER_URL` mặc định khi chạy local là `http://127.0.0.1:5019`. Compose sử dụng địa chỉ nội bộ `http://prediction-service:5019`.

Với stack Docker đã cấu hình ở phần 2:

```powershell
docker compose up -d --build prediction-service doctor-service medical-record-service appointment-service appointment-migrate service-catalog-service frontend
```

Chạy worker trực tiếp trên máy cần Python 3.14. Từ project root:

```powershell
python -m venv prediction-model/.venv
prediction-model/.venv/Scripts/python -m pip install -r prediction-model/requirements-dev.txt
$env:PREDICTION_INTERNAL_TOKEN='<giá trị đã đặt trong .env>'
cd prediction-model
.venv/Scripts/python -m uvicorn api.main:app --host 127.0.0.1 --port 5019 --no-access-log
```

Terminal chạy Doctor Service cũng cần `PREDICTION_INTERNAL_TOKEN` cùng giá trị và `PREDICTION_WORKER_URL=http://127.0.0.1:5019`, ngoài cấu hình DB/JWT đã hướng dẫn. Không cần GPU hoặc chạy lại notebook huấn luyện.

API qua gateway:

- `GET /api/doctors/me/preterm-prediction/model`: danh sách 32 biến, phiên bản checkpoint và ngưỡng.
- `POST /api/medical-records/encounters/:id/preterm-assessment` nhận `expectedVersion` của ca khám, `modelSha256` từ API trên và `features` chứa đủ 32 khóa. Dùng `null` cho thông tin chưa biết. Kết quả được lưu cùng hồ sơ ca khám.
- Tám chỉ báo đã xác nhận từ bài báo có lựa chọn Có/Không, API nhận 1/0 tương ứng; các chỉ báo này không nhận giá trị ngoài 0/1/null. `rf_cesarn` là số lần sinh mổ trước và vẫn là ô nhập số.
- Mỗi trường có câu hỏi gợi ý cho bác sĩ và mục **Cách nhập**; ô số có đơn vị, giới hạn và nút − / +. Các phân nhóm NVSS đã xác minh dùng danh sách tên để chọn. Ba trường `mar_p`, `mbrace`, `x_precare5` được gắn nhãn **Cần mã từ hồ sơ** vì chưa có converter xác minh mã sau chuẩn hóa; thiếu mã thì chọn Chưa biết.
- Cả hai endpoint chỉ dành cho role `DOCTOR`. Điểm trả về là thang 0–1 chưa hiệu chỉnh, **không phải tỷ lệ phần trăm nguy cơ**. Các biến nhận mã số đã xử lý theo NAT2024; xem [contract và giới hạn](prediction-model/README.md).

Chạy kiểm thử từ project root:

```powershell
prediction-model/.venv/Scripts/python -m pytest prediction-model/api -q
cd services
npm.cmd test -- --runInBand --testPathPatterns=prediction.http.spec.ts
npx.cmd nest build doctor-service
cd ../frontend
npm.cmd test -- --run src/modules/doctor/components/DoctorPretermPrediction.test.tsx src/modules/doctor/components/DoctorConsultationDetail.test.tsx
npm.cmd run build
cd ..
```

Để chạy thêm kiểm thử Doctor Service gọi worker thật, giữ worker đang chạy rồi chạy trong terminal khác từ project root:

```powershell
$env:PREDICTION_TEST_WORKER_URL='http://127.0.0.1:5019'
$env:PREDICTION_TEST_INTERNAL_TOKEN='<token của worker đang chạy>'
cd services
npm.cmd test -- --runInBand --testPathPatterns=prediction.http.spec.ts
cd ..
```

Kiểm thử mô hình trích riêng hai class mạng và hàm chuẩn hóa từ notebook được cung cấp để đối chiếu điểm của checkpoint; không thực thi quá trình huấn luyện hay các cell truy cập dữ liệu Kaggle.

### Demo tương tác trên máy local

Các câu trả lời phân nhóm hiển thị thành checkbox; mỗi nhóm chỉ chọn một mục và bấm lại mục đã chọn để xóa. API vẫn nhận một mã số cho mỗi biến. Trang demo dùng lại biểu mẫu của cổng bác sĩ, có hai ca tổng hợp để nạp thử và tính bằng checkpoint thật.

Khi bấm Tính dự đoán, biểu mẫu thu gọn thành thanh tóm tắt và hiển thị animation xử lý ở giữa trang. Kết quả xuất hiện tại cùng vị trí, với điểm số, ngưỡng và thông tin lần tính. Chỉnh sửa dữ liệu mở lại biểu mẫu và giữ các giá trị đã nhập; Đánh giá mới xóa dữ liệu để bắt đầu lại. Có thể Hủy và chỉnh sửa khi đang chờ. Luồng hỗ trợ thiết bị bật giảm chuyển động.

Ở terminal worker, từ project root:

```powershell
$env:PREDICTION_INTERNAL_TOKEN='<token dành riêng cho demo local>'
cd prediction-model
.venv/Scripts/python -m uvicorn api.main:app --host 127.0.0.1 --port 5019 --no-access-log
```

Ở terminal frontend, từ project root:

```powershell
$env:PREDICTION_INTERNAL_TOKEN='<cùng token của worker demo>'
$env:VITE_PREDICTION_DEMO='true'
cd frontend
npm.cmd run dev -- --host 127.0.0.1 --port 3010
```

Mở `http://127.0.0.1:3010/demo/du-doan-sinh-non`, bấm **Nạp ca mẫu A** hoặc **Nạp ca mẫu B**, sau đó **Tính dự đoán**. Với checkpoint hiện tại, điểm lần lượt xấp xỉ 0,0994 và 0,6650; đây là điểm chưa hiệu chỉnh, không phải phần trăm nguy cơ. Có thể sửa / bỏ chọn câu trả lời để tính lại.

Demo chỉ bật khi chạy development với cờ trên. Proxy chỉ nhận kết nối loopback tới hai endpoint metadata/predict, giữ token ở Vite server. Bản production không có route demo; API bác sĩ vẫn yêu cầu đăng nhập như trước.
