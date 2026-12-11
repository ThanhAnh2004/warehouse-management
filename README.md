# WMS Pro — Hệ Thống Quản Lý Kho Hàng Thông Minh (Backend Microservices)

[![NestJS](https://img.shields.io/badge/NestJS-11.x-E0234E?logo=nestjs&logoColor=white)](https://nestjs.com/)
[![TypeScript](https://img.shields.io/badge/TypeScript-5.7-3178C6?logo=typescript&logoColor=white)](https://www.typescriptlang.org/)
[![Python](https://img.shields.io/badge/FastAPI-AI%20XGBoost-009688?logo=fastapi&logoColor=white)](https://fastapi.tiangolo.com/)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-18-4169E1?logo=postgresql&logoColor=white)](https://www.postgresql.org/)
[![MongoDB](https://img.shields.io/badge/MongoDB-Atlas%20%2F%20Local-47A248?logo=mongodb&logoColor=white)](https://www.mongodb.com/)
[![RabbitMQ](https://img.shields.io/badge/RabbitMQ-3--Management-FF6600?logo=rabbitmq&logoColor=white)](https://www.rabbitmq.com/)
[![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)](https://www.docker.com/)

Backend của **WMS Pro** — Hệ thống Quản lý Kho Hàng Điện Máy & Thiết Bị Công Nghệ xây dựng theo kiến trúc **Microservices**, tuân thủ nghiêm ngặt nguyên tắc **Database-per-Service**, giao tiếp bất đồng bộ qua **RabbitMQ Message Bus (kèm Dead Letter Queue)** và tích hợp dịch vụ **AI Dự báo Nhu cầu (Python FastAPI + XGBoost)** hỗ trợ tính toán **EOQ, Safety Stock & Reorder Point (ROP)**.

---

## Kiến Trúc Hệ Thống

```mermaid
flowchart TB
    Client["Web Browser / Client"] --> Proxy["NGINX Reverse Proxy (:80)"]
    Proxy --> FE["React + Vite Frontend (:5173)"]
    Proxy --> GW["API Gateway — NestJS (:8000)\nJWT Auth · RBAC (38 quyền) · Swagger"]

    GW <--> RMQ["RabbitMQ Message Bus (:5672 / UI :15672)\n5 Queues + Dead Letter Exchange (amq.direct)"]
    GW --> AI["Forecasting Service — FastAPI (:8004)\nXGBoost · Scikit-learn · EOQ/ROP"]

    RMQ <--> ID["Identity Service (:8001)\nidentity_queue"]
    RMQ <--> INV["Inventory Service (:8002)\ninventory_queue"]
    RMQ <--> ORD["Order Service (:8006)\norder_queue"]
    RMQ <--> SUP["Supplier Service (:8007)\nsupplier_queue"]
    RMQ <--> NOTI["Notification Service (:3004)\nnotification_queue"]

    ID --> MongoID[("MongoDB\nidentity_db")]
    NOTI --> MongoNoti[("MongoDB\nnotification_db")]
    INV --> PGInv[("PostgreSQL\nwarehouse_inventory")]
    ORD --> PGOrd[("PostgreSQL\nwarehouse_order")]
    SUP --> PGSup[("PostgreSQL\nwarehouse_supplier")]
    AI -. "Read historical sales" .-> PGInv
```

---

## Danh Sách Dịch Vụ & Hạ Tầng (10 Docker Containers)

| Container | Dịch vụ | Công nghệ | Port | Vai trò chính |
| :--- | :--- | :--- | :---: | :--- |
| `warehouse_proxy` | Reverse Proxy | NGINX Alpine | `80` | Định tuyến `/api`, `/uploads`, `/forecast`, Gzip, Rate Limiting, Security Headers |
| `warehouse_frontend` | Web Frontend | React 19 + Vite + NGINX | `5173` | Giao diện người dùng quản trị kho hàng (SPA) |
| `warehouse_api_gateway` | API Gateway | NestJS 11 | `8000` | Điểm vào REST API, xác thực JWT (kèm cache 5s), phân quyền RBAC, Swagger, Upload ảnh, Giám sát hệ thống |
| `warehouse_identity_service` | Identity & RBAC | NestJS 11 + Mongoose | `8001` | Đăng nhập/đổi mật khẩu, quản lý người dùng, ma trận vai trò & 38 quyền hạn chi tiết |
| `warehouse_inventory_service` | Inventory & Ledger | NestJS 11 + TypeORM | `8002` | Danh mục sản phẩm, tồn kho, sơ đồ 3 phân khu / 6 kệ / 21 tầng kệ Multi-SKU, Smart Putaway, Sổ cái giao dịch, Báo cáo BI |
| `warehouse_order_service` | Order Fulfillment | NestJS 11 + TypeORM | `8006` | Đơn hàng bán ra, giữ chỗ tồn kho & hoàn trả bù trừ (Saga), xuất kho trực tiếp qua **Cửa 02** |
| `warehouse_supplier_service` | Procurement & Suppliers | NestJS 11 + TypeORM | `8007` | Nhà cung cấp, bảng giá sỉ theo NCC, Đơn mua hàng (PO), tiếp nhận hàng qua **Cửa 01**, Đặt hàng tự động AI |
| `warehouse_notification_service` | Alerts & Notification | NestJS 11 + Mongoose | `3004` | Cảnh báo thiếu hàng / dư thừa thời gian thực, đồng bộ & chống trùng lặp cảnh báo, gửi email (Nodemailer) |
| `warehouse_forecasting_service` | AI Demand Forecasting | Python FastAPI + XGBoost | `8004` | Dự báo nhu cầu tiêu thụ theo chuỗi thời gian (7/14/30 ngày), gợi ý nhập hàng thông minh |
| `warehouse_rabbitmq` | Message Broker | RabbitMQ 3 Management | `5672` / `15672` | Truyền thông RPC & Event-driven giữa các microservice, hỗ trợ DLQ Replay & Purge |

---

## Kiến Trúc Cơ Sở Dữ Liệu (Database-per-Service)

Mỗi microservice có trạng thái sở hữu một cơ sở dữ liệu độc lập hoàn toàn — không dùng chung bảng giữa các service:

| Microservice | Hệ quản trị CSDL | Tên Database | Các bảng / collection chính |
| :--- | :--- | :--- | :--- |
| **Inventory Service** | PostgreSQL | `warehouse_inventory` | `products`, `inventory`, `locations`, `transactions`, `sagas` |
| **Order Service** | PostgreSQL | `warehouse_order` | `orders`, `order_items`, `pick_lists`, `pick_list_items` |
| **Supplier Service** | PostgreSQL | `warehouse_supplier` | `suppliers`, `supplier_products`, `purchase_orders`, `purchase_order_items` |
| **Identity Service** | MongoDB | `identity_db` | `users`, `roles` |
| **Notification Service** | MongoDB | `notification_db` | `alerts` |

---

## Tính Năng Nổi Bật

- **Phân quyền động RBAC (38 quyền chi tiết):** Hỗ trợ tạo/sửa/xóa vai trò tùy chỉnh, gán quyền riêng cho từng tài khoản, bảo vệ tài khoản `Quản trị viên` gốc và chặn leo thang đặc quyền (`Manager` không thể sửa/xóa `Admin` hay tự nâng quyền).
- **Vận hành kho 2 cửa chuẩn nghiệp vụ:**
  - **Cửa 01 (`IN` — Nhập kho):** Tạo đơn đặt hàng (PO) theo đúng danh mục cung ứng của từng Nhà cung cấp → Duyệt (`APPROVED` / `ORDERED`) → Tiếp nhận hàng vào **Hàng chờ phân kệ** (`DEFAULT_WAREHOUSE`) → Phân bổ lên tầng kệ bằng **Smart Putaway**.
  - **Cửa 02 (`OUT` — Xuất kho):** Lên đơn hàng bán ra → Tự động kiểm tra và khóa tồn kho khả dụng → Xuất kho thực tế hoặc Hủy đơn hoàn trả tồn kho (chỉ `Quản lý kho` & `Quản trị viên` có quyền hủy đơn).
- **Sổ cái kiểm toán giao dịch (Audit Ledger):** Tự động ghi nhận mọi biến động `INBOUND`, `OUTBOUND`, `TRANSFER`, `ADJUSTMENT` kèm mã phiếu ngắn gọn (`NK/XK/DC/KK-YYMMDD-XXXXXX`), người thực hiện thực tế, và nhật ký từng bước xử lý (`COMPLETED`, `FAILED`, `PENDING`).
- **Tích hợp AI & Hỗ trợ ra quyết định tồn kho:** Kết hợp **Global XGBoost Regressor** với mô hình quản trị chuỗi cung ứng kinh điển (**EOQ**, **Safety Stock**, **Reorder Point**) và tính năng kích hoạt **Đặt Hàng Tự Động (AI Auto-PO)**.
- **Giám sát hạ tầng & Message Bus (DLQ):** Kiểm tra sức khỏe TCP/Heartbeat thời gian thực cho toàn bộ 10 dịch vụ hạ tầng, theo dõi số lượng kết nối consumer, tin nhắn chờ và thao tác **Replay / Clear Dead Letter Queue** trực tiếp qua API.

---

## Cấu Trúc Thư Mục Monorepo

```text
warehouse-system/
├── apps/
│   ├── api-gateway/           # REST API Gateway, AuthGuard, PermissionsGuard, Swagger
│   ├── identity-service/      # Xác thực JWT, quản lý User & Role RBAC (MongoDB)
│   ├── inventory-service/     # Sản phẩm, Tồn kho, Kệ kho, Giao dịch, Báo cáo (PostgreSQL)
│   ├── order-service/         # Đơn hàng bán ra & điều phối giữ chỗ tồn kho (PostgreSQL)
│   ├── supplier-service/      # Nhà cung cấp, Bảng giá sỉ & Đơn mua hàng PO (PostgreSQL)
│   ├── notification-service/  # Cảnh báo thiếu/dư tồn kho & Email (MongoDB)
│   └── forecasting-service/   # Dịch vụ Python FastAPI + XGBoost dự báo nhu cầu
├── nginx/
│   └── nginx.conf             # Cấu hình NGINX Reverse Proxy
├── public/uploads/            # Thư mục lưu ảnh sản phẩm & ảnh đại diện (mount volume)
├── Dockerfile.nest            # Multi-stage Dockerfile build từng ứng dụng NestJS
├── docker-compose.yml         # Khởi chạy toàn bộ 10 container của hệ thống
├── nest-cli.json              # Cấu hình NestJS Monorepo (6 ứng dụng)
└── .env.example               # Biến môi trường mẫu
```

---

## Biến Môi Trường Quan Trọng

Tạo file `.env.docker` (cho Docker Compose) hoặc `.env` (chạy cục bộ) dựa trên `.env.example`:

```env
# API Gateway & Security
API_GATEWAY_PORT=8000
JWT_SECRET=your_super_secret_key
JWT_EXPIRES_IN=1d

# PostgreSQL (Database-per-Service)
POSTGRES_HOST=host.docker.internal
POSTGRES_PORT=5432
POSTGRES_USER=postgres
POSTGRES_PASSWORD=your_password
POSTGRES_DB_INVENTORY=warehouse_inventory
POSTGRES_DB_ORDER=warehouse_order
POSTGRES_DB_SUPPLIER=warehouse_supplier

# MongoDB (Atlas hoặc Local)
MONGODB_URI_IDENTITY=mongodb://localhost:27017/identity_db
MONGODB_URI_NOTIFICATION=mongodb://localhost:27017/notification_db

# RabbitMQ Message Bus
RABBITMQ_URL=amqp://guest:guest@warehouse_rabbitmq:5672
RABBITMQ_HOST=warehouse_rabbitmq
RABBITMQ_PORT=5672
RABBITMQ_MGMT_PORT=15672

# Python AI Forecasting Service
FORECASTING_SERVICE_HOST=forecasting-service
FORECASTING_SERVICE_PORT=8004
```

---

## Hướng Dẫn Cài Đặt & Chạy Hệ Thống

### Yêu cầu môi trường
- **Docker & Docker Compose** (khuyên dùng)
- **PostgreSQL 16+** với 3 database đã tạo sẵn: `warehouse_inventory`, `warehouse_order`, `warehouse_supplier`
- **MongoDB** (Local hoặc MongoDB Atlas) với 2 database: `identity_db`, `notification_db`
- *(Nếu chạy cục bộ không qua Docker)*: **Node.js 22+**, **Python 3.10+**, **RabbitMQ 3**

### Cách 1: Chạy toàn bộ hệ thống bằng Docker Compose *(Khuyên dùng)*

```bash
# 1. Vào thư mục backend
cd warehouse-system

# 2. Cấu hình file .env.docker phù hợp với kết nối PostgreSQL / MongoDB của bạn

# 3. Build và khởi chạy toàn bộ 10 container
docker compose up -d --build

# 4. Kiểm tra trạng thái container
docker ps
```

Sau khi khởi chạy thành công:
- **Frontend Web App:** `http://localhost:5173` (hoặc qua NGINX Proxy `http://localhost`)
- **API Gateway:** `http://localhost:8000`
- **Swagger API Docs:** `http://localhost:8000/api-docs`
- **Python AI Forecasting Docs:** `http://localhost:8004/docs`
- **RabbitMQ Management UI:** `http://localhost:15672` (`guest` / `guest`)

### Cách 2: Cài đặt & biên dịch cục bộ (Development)

```bash
# Cài đặt thư viện Node.js
npm install

# Biên dịch từng microservice NestJS
npx nest build api-gateway
npx nest build identity-service
npx nest build inventory-service
npx nest build order-service
npx nest build supplier-service
npx nest build notification-service

# Khởi chạy ở chế độ watch (mỗi service trên 1 terminal)
npx nest start api-gateway --watch
npx nest start identity-service --watch
npx nest start inventory-service --watch
npx nest start order-service --watch
npx nest start supplier-service --watch
npx nest start notification-service --watch
```

Chạy dịch vụ AI Python (tùy chọn chạy cục bộ):

```bash
cd apps/forecasting-service
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8004 --reload
```

---

## Tài Khoản Mẫu (Seed Data)

Hệ thống tự động khởi tạo 3 tài khoản tương ứng 3 vai trò tiêu chuẩn (mật khẩu chung: `123456`):

| Vai trò | Email | Mật khẩu | Số quyền | Phạm vi chính |
| :--- | :--- | :---: | :---: | :--- |
| **Quản trị viên** | `admin@gmail.com` | `123456` | `38 / 38` | Toàn quyền vận hành, RBAC, người dùng & giám sát hạ tầng |
| **Quản lý kho** | `manager@gmail.com` | `123456` | `33 / 38` | Điều hành kho, thu mua, đơn hàng, báo cáo BI & quản lý nhân sự kho (không sửa/xóa Admin) |
| **Nhân viên kho** | `staff@gmail.com` | `123456` | `13 / 38` | Xem tồn kho, xếp/chuyển kệ, tiếp nhận PO Cửa 01, xuất đơn Cửa 02 & tạo báo cáo kiểm kê |

---

## Các Nhóm Endpoint Chính (API Gateway `:8000`)

| Prefix | Mô tả |
| :--- | :--- |
| `/auth/*` | Đăng nhập, đổi mật khẩu, xác thực phiên JWT |
| `/users/*` | Quản lý tài khoản, vai trò (`roles`) và danh mục 38 quyền (`permissions`) |
| `/inventory/*` | Sản phẩm (lọc danh mục + `stockStatus`), tồn kho, sơ đồ 21 tầng kệ, Smart Putaway, phân bổ & điều chuyển kệ, dự báo AI |
| `/transactions/*` | Sổ cái giao dịch kho, nhật ký tiến trình (`/:id/saga`), quản lý phiếu kiểm kê & điều chỉnh (`/adjustments`) |
| `/orders/*` | Tạo đơn hàng bán ra, xuất kho Cửa 02 (`/dispatch`), hủy đơn hoàn tồn (`/cancel`) |
| `/procurement/*` | Nhà cung cấp, danh mục giá sỉ NCC, đơn mua hàng PO, duyệt/nhận hàng Cửa 01, kích hoạt AI Auto-PO (`/trigger-auto-po`) |
| `/reports/*` | Tổng hợp KPI tồn kho, xu hướng nhập/xuất, phân tích sức khỏe tồn kho & dự báo tổng hợp |
| `/notifications/*` | Danh sách cảnh báo tồn kho, đồng bộ cảnh báo trực tiếp, đánh dấu đã đọc & xóa cảnh báo |
| `/system/*` | Giám sát sức khỏe 10 dịch vụ hạ tầng (`/health`) & quản trị RabbitMQ DLQ (`/message-bus/*`) |

---

## Kiểm Thử & Chất Lượng Mã Nguồn

```bash
# Chạy unit tests
npm run test

# Kiểm tra lint & format
npm run lint
npm run format
```
