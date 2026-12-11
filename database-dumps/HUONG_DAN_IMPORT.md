# Hướng Dẫn Import 3 Database PostgreSQL Cho Thành Viên Nhóm (WMS Pro)

Thư mục này chứa bản sao lưu đầy đủ cấu trúc bảng + dữ liệu thực tế của **3 cơ sở dữ liệu PostgreSQL** (kiến trúc *Database-per-Service*), đã chuẩn hóa định dạng UTF-8 chuẩn SQL (tương thích **PostgreSQL 14–18**, chạy trực tiếp được trên cả **pgAdmin 4 Query Tool** và dòng lệnh **`psql`**):

| File SQL | Database đích | Dung lượng | Dữ liệu bao gồm |
| :--- | :--- | :---: | :--- |
| `warehouse_inventory.sql` | `warehouse_inventory` | ~10,2 MB | `products` (74), `inventories` (71), `locations` (21), `saga_instances` (16), `transactions` (27.927) |
| `warehouse_order.sql` | `warehouse_order` | ~24 KB | `orders` (9), `order_items` (13), `pick_lists` (7), `pick_list_items` (11) |
| `warehouse_supplier.sql` | `warehouse_supplier` | ~32 KB | `suppliers` (15), `supplier_products` (73), `purchase_orders` (8), `purchase_order_items` (13) |

---

## Cách 1: Chạy 1 lệnh tự động trên Windows PowerShell *(Nhanh nhất)*

Mở PowerShell tại thư mục `warehouse-system\database-dumps` và chạy:

```powershell
powershell -ExecutionPolicy Bypass -File .\restore-all.ps1 -PgUser postgres -PgPassword "MAT_KHAU_POSTGRES_CUA_BAN"
```

Script sẽ tự động tìm `psql.exe`, tạo đủ 3 database (nếu chưa có) và nạp nguyên vẹn dữ liệu vào từng database.

---

## Cách 2: Import trực tiếp bằng pgAdmin 4

1. Mở **pgAdmin 4**, kết nối tới server PostgreSQL của bạn.
2. Nhấp chuột phải vào **Databases** → **Create → Database...**, lần lượt tạo 3 database trống (Encoding `UTF8`):
   - `warehouse_inventory`
   - `warehouse_order`
   - `warehouse_supplier`
   *(Hoặc mở Query Tool ở database `postgres` và chạy từng câu lệnh trong file `00_create_databases.sql`.)*
3. Với **từng database** vừa tạo:
   - Nhấp chuột phải vào database đó (ví dụ `warehouse_inventory`) → chọn **Query Tool**.
   - Bấm biểu tượng **Open File** (mở file) trên thanh công cụ → chọn đúng file `.sql` tương ứng (`warehouse_inventory.sql`).
   - Bấm **Execute / Run (F5)** và chờ báo **Query returned successfully**. *(Riêng `warehouse_inventory.sql` có 26.872 giao dịch nên sẽ mất khoảng 2–5 giây.)*
4. Lặp lại Bước 3 cho `warehouse_order` (`warehouse_order.sql`) và `warehouse_supplier` (`warehouse_supplier.sql`).

---

## Bước Cuối: Cập Nhật `.env.docker` & Chạy Hệ Thống

1. Trong `warehouse-system/.env.docker`, sửa lại thông tin tài khoản PostgreSQL đúng với máy của bạn:
   ```env
   POSTGRES_HOST=host.docker.internal
   POSTGRES_PORT=5432
   POSTGRES_USER=postgres
   POSTGRES_PASSWORD=MAT_KHAU_POSTGRES_CUA_BAN
   POSTGRES_DB_INVENTORY=warehouse_inventory
   POSTGRES_DB_ORDER=warehouse_order
   POSTGRES_DB_SUPPLIER=warehouse_supplier
   ```
2. Khởi chạy hệ thống:
   ```bash
   cd warehouse-system
   docker compose up -d --build
   ```
3. Truy cập `http://localhost:5173` và đăng nhập bằng một trong 3 tài khoản mặc định (mật khẩu chung `123456`):
   - `admin@gmail.com` (`Quản trị viên`)
   - `manager@gmail.com` (`Quản lý kho`)
   - `staff@gmail.com` (`Nhân viên kho`)

> **Lưu ý về MongoDB:** 2 database `identity_db` (Tài khoản/Phân quyền) và `notification_db` (Cảnh báo) đang kết nối qua MongoDB URI trong `.env.docker` (nếu nhóm dùng chung MongoDB Atlas trong `.env.docker` thì không cần import MongoDB; nếu chạy MongoDB local riêng, `identity-service` sẽ tự seed 3 tài khoản + 38 quyền khi khởi động).
