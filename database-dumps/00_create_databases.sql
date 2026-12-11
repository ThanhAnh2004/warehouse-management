-- =============================================================================
-- WMS Pro — Tạo 3 Cơ Sở Dữ Liệu PostgreSQL (Database-per-Service)
-- Chạy từng dòng trong pgAdmin 4 Query Tool (kết nối tới database mặc định `postgres`)
-- hoặc chạy bằng psql: psql -U postgres -f 00_create_databases.sql
-- =============================================================================

CREATE DATABASE warehouse_inventory WITH ENCODING 'UTF8';
CREATE DATABASE warehouse_order WITH ENCODING 'UTF8';
CREATE DATABASE warehouse_supplier WITH ENCODING 'UTF8';
