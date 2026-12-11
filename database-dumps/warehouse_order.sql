--
-- PostgreSQL database dump
--


-- Dumped from database version 18.0
-- Dumped by pg_dump version 18.0

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

ALTER TABLE IF EXISTS ONLY public.order_items DROP CONSTRAINT IF EXISTS "FK_f1d359a55923bb45b057fbdab0d";
ALTER TABLE IF EXISTS ONLY public.pick_list_items DROP CONSTRAINT IF EXISTS "FK_831da2a83aafbe4eb3c6de80567";
ALTER TABLE IF EXISTS ONLY public.orders DROP CONSTRAINT IF EXISTS "UQ_59b0c3b34ea0fa5562342f24143";
ALTER TABLE IF EXISTS ONLY public.pick_lists DROP CONSTRAINT IF EXISTS "PK_b2f47c787eadd2d040726f21f83";
ALTER TABLE IF EXISTS ONLY public.pick_list_items DROP CONSTRAINT IF EXISTS "PK_9dcc76a43d958a92f4471eb4b32";
ALTER TABLE IF EXISTS ONLY public.orders DROP CONSTRAINT IF EXISTS "PK_710e2d4957aa5878dfe94e4ac2f";
ALTER TABLE IF EXISTS ONLY public.order_items DROP CONSTRAINT IF EXISTS "PK_005269d8574e6fac0493715c308";
DROP TABLE IF EXISTS public.pick_lists;
DROP TABLE IF EXISTS public.pick_list_items;
DROP TABLE IF EXISTS public.orders;
DROP TABLE IF EXISTS public.order_items;
DROP TYPE IF EXISTS public.pick_lists_status_enum;
DROP TYPE IF EXISTS public.orders_status_enum;
DROP TYPE IF EXISTS public.orders_ordertype_enum;
--
-- Name: uuid-ossp; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA public;


--
-- Name: EXTENSION "uuid-ossp"; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION "uuid-ossp" IS 'generate universally unique identifiers (UUIDs)';


--
-- Name: orders_ordertype_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.orders_ordertype_enum AS ENUM (
    'RETAIL_ONLINE',
    'STORE_TRANSFER',
    'WARRANTY_DISPATCH'
);


--
-- Name: orders_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.orders_status_enum AS ENUM (
    'PENDING',
    'ALLOCATED',
    'PICKING',
    'PACKED',
    'DISPATCHED',
    'CANCELLED',
    'OUT_OF_STOCK'
);


--
-- Name: pick_lists_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.pick_lists_status_enum AS ENUM (
    'PENDING',
    'IN_PROGRESS',
    'COMPLETED'
);


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: order_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.order_items (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    "orderId" uuid NOT NULL,
    "productId" character varying NOT NULL,
    "productName" character varying NOT NULL,
    sku character varying NOT NULL,
    quantity integer NOT NULL,
    "allocatedQuantity" integer DEFAULT 0 NOT NULL,
    "unitPrice" numeric(15,2) DEFAULT '0'::numeric NOT NULL,
    subtotal numeric(15,2) DEFAULT '0'::numeric NOT NULL,
    "locationCode" character varying,
    zone character varying
);


--
-- Name: orders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.orders (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    "orderNumber" character varying NOT NULL,
    "customerName" character varying NOT NULL,
    "customerPhone" character varying,
    "shippingAddress" character varying,
    "orderType" public.orders_ordertype_enum DEFAULT 'RETAIL_ONLINE'::public.orders_ordertype_enum NOT NULL,
    status public.orders_status_enum DEFAULT 'PENDING'::public.orders_status_enum NOT NULL,
    priority character varying DEFAULT 'NORMAL'::character varying NOT NULL,
    "totalAmount" numeric(15,2) DEFAULT '0'::numeric NOT NULL,
    notes character varying,
    "sagaTrace" jsonb,
    "createdAt" timestamp without time zone DEFAULT now() NOT NULL,
    "updatedAt" timestamp without time zone DEFAULT now() NOT NULL,
    "shippingFee" numeric(15,2) DEFAULT '50000'::numeric
);


--
-- Name: pick_list_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pick_list_items (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    "pickListId" uuid NOT NULL,
    "productId" character varying NOT NULL,
    "productName" character varying NOT NULL,
    sku character varying NOT NULL,
    "locationCode" character varying DEFAULT 'A01'::character varying NOT NULL,
    zone character varying DEFAULT 'Khu Nhặt Hàng Nhanh'::character varying NOT NULL,
    "quantityToPick" integer NOT NULL,
    "pickedQuantity" integer DEFAULT 0 NOT NULL,
    "serialNumbers" text,
    "isPicked" boolean DEFAULT false NOT NULL
);


--
-- Name: pick_lists; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pick_lists (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    "orderId" character varying NOT NULL,
    "orderNumber" character varying NOT NULL,
    "pickerName" character varying,
    status public.pick_lists_status_enum DEFAULT 'PENDING'::public.pick_lists_status_enum NOT NULL,
    "startedAt" timestamp without time zone,
    "completedAt" timestamp without time zone,
    "createdAt" timestamp without time zone DEFAULT now() NOT NULL,
    "updatedAt" timestamp without time zone DEFAULT now() NOT NULL
);


--
-- Data for Name: order_items; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.order_items VALUES
	('76c4cfc9-b1c5-4901-ba77-a269fa4e8a4e', '1844ebd1-53b9-455b-ba0a-f1ddd12975b4', '09999999-9999-9999-9999-999999999999', 'Sony PlayStation 5 Console Slim', 'SONY-PS5-SLIM', 3, 3, 13990000.00, 41970000.00, 'B01', 'Khu Thiết Bị Giải Trí'),
	('d00f5277-df73-40b9-8570-ac69a131586e', '1844ebd1-53b9-455b-ba0a-f1ddd12975b4', '10101010-1010-1010-1010-101010101010', 'Apple Watch Ultra 2 GPS + Cellular', 'APW-ULTRA2', 2, 2, 21990000.00, 43980000.00, 'A02', 'Khu Đồ Đeo Cao Cấp'),
	('1fe45cdf-f370-4101-8df9-f1d07f4671bb', '607f29e5-3193-4b39-8629-e89b720f69fe', '05555555-5555-5555-5555-555555555555', 'iPad Pro 11-inch M4 Wi-Fi 256GB', 'IPAD-M4-11', 1, 1, 28990000.00, 28990000.00, 'A01', 'Khu Apple Flagship'),
	('e3166441-a1c7-49e5-a5ca-b04e450d9694', '607f29e5-3193-4b39-8629-e89b720f69fe', 'b3c8a1b6-413d-40e6-b3f8-06f8c2b7c81a', 'HP Spectre x360 14 OLED Touch', 'HPP-SPECTRE14', 1, 1, 46990000.00, 46990000.00, 'A04', 'Khu Laptop Ultrabook'),
	('acf94c8c-1e3a-4517-a377-676d1473a9c8', 'bbb6a19a-af72-479a-a775-4a69a8d49084', '07777777-7777-7777-7777-777777777777', 'LG C3 65-inch OLED 4K Smart TV', 'LG-65C3-OLED', 2, 2, 42990000.00, 85980000.00, 'B01', 'Khu Tivi Màn Hình Lớn'),
	('3966017d-81a2-464f-917a-eaaec65f6518', 'bbb6a19a-af72-479a-a775-4a69a8d49084', '4f04c363-e945-4b3b-9d3f-8b8462ff654a', 'Ampli Receiver Denon AVR-X2800H 7.2ch', 'DEN-AVR-X2800H', 1, 1, 21990000.00, 21990000.00, 'B03', 'Khu Dàn Âm Thanh'),
	('0136bf0e-786f-48f4-b651-5129ae2587c5', 'ebb835b2-efe8-41a5-b7e6-794619b2d5f4', '26262626-2626-2626-2626-262626262626', 'SteelSeries Arctis Nova Pro Wireless', 'STEEL-NOVA-PRO', 3, 3, 9490000.00, 28470000.00, 'C01', 'Khu Phụ Kiện Gaming'),
	('4c49d329-f366-41c4-b55a-a2ce7c859ed2', 'ebb835b2-efe8-41a5-b7e6-794619b2d5f4', '12121212-1212-1212-1212-121212121212', 'Logitech MX Master 3S Mouse', 'LOGI-MXM3S', 5, 5, 2490000.00, 12450000.00, 'C02', 'Khu Chuột & Phím Văn Phòng'),
	('839ca72a-c2f1-4e9d-ad47-c23152c135c7', '7fa9179c-d196-4246-be0a-f6006c226990', '18181818-1818-1818-1818-181818181818', 'Fujifilm X-T5 Mirrorless Camera Body', 'FUJI-XT5-BODY', 1, 1, 43990000.00, 43990000.00, 'B04', 'Khu Máy Ảnh Kỹ Thuật Số'),
	('d0ccf869-d8e2-47c1-a457-b535ea60e01b', 'a821a7ad-e7b3-4cc4-894c-1bd0a6b0c989', '13131313-1313-1313-1313-131313131313', 'ASUS ROG Swift PG32UCDM 32-inch 4K OLED', 'MON-ROG-PG32', 1, 1, 36990000.00, 36990000.00, 'A03', 'Khu Màn Hình Chuyên Dụng'),
	('90713027-e5dc-455a-97de-ae98c4bc692a', 'ced786b9-1fb2-4653-9b2c-ac9176a132f1', '07777777-7777-7777-7777-777777777777', 'LG C3 65-inch OLED 4K Smart TV', 'LG-65C3-OLED', 99, 0, 42990000.00, 4256010000.00, 'B01', 'Khu Tivi Màn Hình Lớn'),
	('f0f5d432-27ed-4dd9-be57-be66c1bbda02', '135aad7e-c1ef-4bde-8523-bc8625a176ba', '90919f78-8bc2-465d-ab53-174607d9533b', 'test', 'TEST', 1, 0, 123000.00, 123000.00, NULL, NULL),
	('0fc8ae25-541c-49ed-a697-18694bdc5e34', '47a6dc96-4472-495b-87ba-449b8d025d1a', '06106432-ac24-40a0-beec-21042ac7561f', 'Ổ cứng SSD M.2 NVMe Samsung 990 PRO 2TB', 'SAM-990PRO-2TB', 1, 1, 5490000.00, 5490000.00, 'D02', 'Khu Mật Độ Cao');


--
-- Data for Name: orders; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.orders VALUES
	('1844ebd1-53b9-455b-ba0a-f1ddd12975b4', 'ORD-20261119-001', 'Siêu thị Điện Máy Xanh số 128 Trần Não', '0987654321', '128 Trần Não, P. An Khánh, TP. Thủ Đức, TP. HCM', 'STORE_TRANSFER', 'DISPATCHED', 'HIGH', 85950000.00, 'Cấp hàng chi nhánh khẩn cấp cho sự kiện khai trương cuối tuần.', '[{"step": "ORDER_INIT", "action": "Khởi tạo đơn hàng từ cổng bán lẻ / siêu thị", "status": "SUCCESS", "timestamp": "2026-11-18T10:04:33.772Z"}, {"step": "INVENTORY_RESERVE", "action": "Phân tán Saga: Khóa giữ thành công số lượng tồn kho khả dụng", "status": "SUCCESS", "timestamp": "2026-11-18T10:04:34.272Z"}, {"step": "PICK_LIST_DISPATCH", "action": "Tự động tạo Phiếu Soạn Hàng (Pick List) tối ưu vị trí kệ", "status": "SUCCESS", "timestamp": "2026-11-18T10:04:34.772Z"}, {"step": "SAGA_COMPLETED", "action": "Giao dịch phân tán Saga hoàn tất an toàn 100%", "status": "SUCCESS", "timestamp": "2026-11-18T10:04:35.272Z"}]', '2026-11-18 17:04:33.772', '2026-11-19 11:04:33.772', 50000.00),
	('607f29e5-3193-4b39-8629-e89b720f69fe', 'ORD-20261119-002', 'Nguyễn Hoàng Long (Khách VIP Bán Lẻ)', '0918234567', 'Biệt thự Lucasta, Đường Liên Phường, P. Phú Hữu, TP. Thủ Đức', 'RETAIL_ONLINE', 'PACKED', 'HIGH', 75980000.00, 'Khách yêu cầu bọc chống sốc 3 lớp, giao trước 17h.', '[{"step": "ORDER_INIT", "action": "Khởi tạo đơn hàng từ cổng bán lẻ / siêu thị", "status": "SUCCESS", "timestamp": "2026-11-18T20:04:33.772Z"}, {"step": "INVENTORY_RESERVE", "action": "Phân tán Saga: Khóa giữ thành công số lượng tồn kho khả dụng", "status": "SUCCESS", "timestamp": "2026-11-18T20:04:34.272Z"}, {"step": "PICK_LIST_DISPATCH", "action": "Tự động tạo Phiếu Soạn Hàng (Pick List) tối ưu vị trí kệ", "status": "SUCCESS", "timestamp": "2026-11-18T20:04:34.772Z"}, {"step": "SAGA_COMPLETED", "action": "Giao dịch phân tán Saga hoàn tất an toàn 100%", "status": "SUCCESS", "timestamp": "2026-11-18T20:04:35.272Z"}]', '2026-11-19 03:04:33.772', '2026-11-19 11:04:33.78', 50000.00),
	('bbb6a19a-af72-479a-a775-4a69a8d49084', 'ORD-20261119-003', 'Trung tâm Bách Hóa Xanh & ĐMX Quận 7', '0903889922', 'Số 500 Nguyễn Thị Thập, P. Tân Phong, Quận 7, TP. HCM', 'STORE_TRANSFER', 'PICKING', 'NORMAL', 107970000.00, 'Đang gom hàng trên line pallet số 3.', '[{"step": "ORDER_INIT", "action": "Khởi tạo đơn hàng từ cổng bán lẻ / siêu thị", "status": "SUCCESS", "timestamp": "2026-11-18T23:04:33.772Z"}, {"step": "INVENTORY_RESERVE", "action": "Phân tán Saga: Khóa giữ thành công số lượng tồn kho khả dụng", "status": "SUCCESS", "timestamp": "2026-11-18T23:04:34.272Z"}, {"step": "PICK_LIST_DISPATCH", "action": "Tự động tạo Phiếu Soạn Hàng (Pick List) tối ưu vị trí kệ", "status": "SUCCESS", "timestamp": "2026-11-18T23:04:34.772Z"}, {"step": "SAGA_COMPLETED", "action": "Giao dịch phân tán Saga hoàn tất an toàn 100%", "status": "SUCCESS", "timestamp": "2026-11-18T23:04:35.272Z"}]', '2026-11-19 06:04:33.772', '2026-11-19 11:04:33.784', 50000.00),
	('ebb835b2-efe8-41a5-b7e6-794619b2d5f4', 'ORD-20261119-004', 'Công ty CP Công Nghệ VNG Campus', '02838668899', 'Z06 Đường số 13, KCX Tân Thuận, Quận 7, TP. HCM', 'RETAIL_ONLINE', 'ALLOCATED', 'HIGH', 40920000.00, 'Đơn hàng trang bị thiết bị văn phòng lập trình viên.', '[{"step": "ORDER_INIT", "action": "Khởi tạo đơn hàng từ cổng bán lẻ / siêu thị", "status": "SUCCESS", "timestamp": "2026-11-19T02:04:33.772Z"}, {"step": "INVENTORY_RESERVE", "action": "Phân tán Saga: Khóa giữ thành công số lượng tồn kho khả dụng", "status": "SUCCESS", "timestamp": "2026-11-19T02:04:34.272Z"}, {"step": "PICK_LIST_DISPATCH", "action": "Tự động tạo Phiếu Soạn Hàng (Pick List) tối ưu vị trí kệ", "status": "SUCCESS", "timestamp": "2026-11-19T02:04:34.772Z"}, {"step": "SAGA_COMPLETED", "action": "Giao dịch phân tán Saga hoàn tất an toàn 100%", "status": "SUCCESS", "timestamp": "2026-11-19T02:04:35.272Z"}]', '2026-11-19 09:04:33.772', '2026-11-19 11:04:33.787', 50000.00),
	('7fa9179c-d196-4246-be0a-f6006c226990', 'ORD-20261119-005', 'Trần Thị Thanh Vân (Khách đặt online)', '0945112233', 'Chung cư Vinhomes Central Park, Park 5, Q. Bình Thạnh, TP. HCM', 'RETAIL_ONLINE', 'DISPATCHED', 'NORMAL', 43990000.00, 'Đã bàn giao cho đơn vị chuyển phát nhanh Viettel Post qua Cửa 02.', '[{"step": "ORDER_INIT", "action": "Khởi tạo đơn hàng từ cổng bán lẻ / siêu thị", "status": "SUCCESS", "timestamp": "2026-11-18T00:04:33.772Z"}, {"step": "INVENTORY_RESERVE", "action": "Phân tán Saga: Khóa giữ thành công số lượng tồn kho khả dụng", "status": "SUCCESS", "timestamp": "2026-11-18T00:04:34.272Z"}, {"step": "PICK_LIST_DISPATCH", "action": "Tự động tạo Phiếu Soạn Hàng (Pick List) tối ưu vị trí kệ", "status": "SUCCESS", "timestamp": "2026-11-18T00:04:34.772Z"}, {"step": "SAGA_COMPLETED", "action": "Giao dịch phân tán Saga hoàn tất an toàn 100%", "status": "SUCCESS", "timestamp": "2026-11-18T00:04:35.272Z"}]', '2026-11-18 07:04:33.772', '2026-11-19 11:04:33.791', 50000.00),
	('a821a7ad-e7b3-4cc4-894c-1bd0a6b0c989', 'ORD-20261119-006', 'Trung tâm Bảo Hành ASUS & ROG TP.HCM', '02839308888', '285 Cách Mạng Tháng 8, Phường 12, Quận 10, TP. HCM', 'WARRANTY_DISPATCH', 'ALLOCATED', 'NORMAL', 36990000.00, 'Xuất đổi trả bảo hành theo chính sách 1 đổi 1 của hãng.', '[{"step": "ORDER_INIT", "action": "Khởi tạo đơn hàng từ cổng bán lẻ / siêu thị", "status": "SUCCESS", "timestamp": "2026-11-19T03:04:33.772Z"}, {"step": "INVENTORY_RESERVE", "action": "Phân tán Saga: Khóa giữ thành công số lượng tồn kho khả dụng", "status": "SUCCESS", "timestamp": "2026-11-19T03:04:34.272Z"}, {"step": "PICK_LIST_DISPATCH", "action": "Tự động tạo Phiếu Soạn Hàng (Pick List) tối ưu vị trí kệ", "status": "SUCCESS", "timestamp": "2026-11-19T03:04:34.772Z"}, {"step": "SAGA_COMPLETED", "action": "Giao dịch phân tán Saga hoàn tất an toàn 100%", "status": "SUCCESS", "timestamp": "2026-11-19T03:04:35.272Z"}]', '2026-11-19 10:04:33.772', '2026-11-19 11:04:33.794', 50000.00),
	('ced786b9-1fb2-4653-9b2c-ac9176a132f1', 'ORD-20261119-007', 'Lê Minh Đạt (Thử nghiệm Saga Bù Trừ)', '0919998877', 'Tòa nhà Pearl Plaza, 561A Điện Biên Phủ, Q. Bình Thạnh', 'RETAIL_ONLINE', 'OUT_OF_STOCK', 'NORMAL', 4256010000.00, 'Đơn hàng vượt quá tồn kho khả dụng - Kích hoạt giao dịch bù trừ Saga hoàn trả tồn kho tự động.', '[{"step": "ORDER_INIT", "action": "Khởi tạo đơn hàng số lượng lớn", "status": "SUCCESS", "timestamp": "2026-11-19T00:04:33.772Z"}, {"step": "INVENTORY_RESERVE", "action": "Lỗi: Số lượng yêu cầu (99) vượt quá tồn kho khả dụng thực tế", "status": "FAILED", "timestamp": "2026-11-19T00:04:34.372Z"}, {"step": "COMPENSATE_INVENTORY", "action": "Kích hoạt giao dịch bù trừ (Compensating Transaction): Giải phóng toàn bộ khóa tồn", "status": "COMPENSATED", "timestamp": "2026-11-19T00:04:34.872Z"}, {"step": "ORDER_CANCELLED", "action": "Đơn hàng chuyển trạng thái OUT_OF_STOCK đảm bảo toàn vẹn dữ liệu ACID", "status": "FAILED", "timestamp": "2026-11-19T00:04:35.372Z"}]', '2026-11-19 07:04:33.772', '2026-11-19 11:04:33.795', 50000.00),
	('47a6dc96-4472-495b-87ba-449b8d025d1a', 'ORD-20261210-009', 'test', '0987654321', 'test', 'RETAIL_ONLINE', 'DISPATCHED', 'NORMAL', 5540000.00, '', '[{"step": "ORDER_CREATED", "action": "Khởi tạo đơn hàng ORD-20261210-009", "status": "SUCCESS", "timestamp": "2026-12-10T13:59:34.353Z"}, {"step": "STOCK_RESERVED", "action": "Khóa thành công 1 chiếc [SAM-990PRO-2TB] tại vị trí D02", "status": "SUCCESS", "timestamp": "2026-12-10T13:59:34.449Z"}, {"step": "SAGA_ALLOCATED", "action": "Tất cả sản phẩm đã được khóa tồn kho an toàn (100% Allocated). Sinh phiếu soạn hàng.", "status": "SUCCESS", "timestamp": "2026-12-10T13:59:34.450Z"}, {"step": "ORDER_PACKED", "action": "Đã hoàn tất nhặt hàng tại kệ & đóng gói kèm mã Serial/IMEI. Sẵn sàng xuất xưởng.", "status": "SUCCESS", "timestamp": "2026-12-10T14:00:12.573Z"}, {"step": "ORDER_DISPATCHED", "action": "Đã xuất kho thực tế qua [CẢNG A] CỬA XUẤT HÀNG (CỬA 02 - OUT). Hoàn tất toàn bộ chu trình Saga.", "status": "SUCCESS", "timestamp": "2026-12-10T14:00:44.780Z"}]', '2026-12-10 20:59:34.353311', '2026-12-10 21:00:44.787109', 50000.00),
	('135aad7e-c1ef-4bde-8523-bc8625a176ba', 'ORD-20261210-008', 'anh', '0987654321', 'test', 'STORE_TRANSFER', 'OUT_OF_STOCK', 'NORMAL', 173000.00, '', '[{"step": "ORDER_CREATED", "action": "Khởi tạo đơn hàng ORD-20261210-008", "status": "SUCCESS", "timestamp": "2026-12-10T13:58:46.582Z"}, {"step": "SAGA_COMPENSATED", "action": "Giao dịch bù trừ kích hoạt: Mở khóa hàng trả lại kho. Lý do: Không đủ tồn kho khả dụng (Yêu cầu: 1, Khả dụng: 0)", "status": "FAILED", "timestamp": "2026-12-10T13:58:46.739Z"}]', '2026-12-10 20:58:46.588128', '2026-12-10 20:58:46.752824', 50000.00);


--
-- Data for Name: pick_list_items; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.pick_list_items VALUES
	('ade9d09f-f129-4483-8319-7adba2babfee', '5ccd254d-32b5-4827-b505-9fb5b1387b77', '09999999-9999-9999-9999-999999999999', 'Sony PlayStation 5 Console Slim', 'SONY-PS5-SLIM', 'B01', 'Khu Thiết Bị Giải Trí', 3, 3, 'PS5-VN-00981, PS5-VN-00982, PS5-VN-00983', true),
	('8aa86fff-aab4-40d1-9c0b-935e4ce08ba6', '5ccd254d-32b5-4827-b505-9fb5b1387b77', '10101010-1010-1010-1010-101010101010', 'Apple Watch Ultra 2 GPS + Cellular', 'APW-ULTRA2', 'A02', 'Khu Đồ Đeo Cao Cấp', 2, 2, 'IMEI-354890123456789, IMEI-354890123456790', true),
	('a4139e8a-3885-4c40-a194-9999eb1a6a7c', 'd1d2baa6-4b65-4322-8119-b2cd6657d10b', '05555555-5555-5555-5555-555555555555', 'iPad Pro 11-inch M4 Wi-Fi 256GB', 'IPAD-M4-11', 'A01', 'Khu Apple Flagship', 1, 1, 'DMPG70X9M4P1', true),
	('59a40c94-9ffc-4b7c-9328-f327e53129af', 'd1d2baa6-4b65-4322-8119-b2cd6657d10b', 'b3c8a1b6-413d-40e6-b3f8-06f8c2b7c81a', 'HP Spectre x360 14 OLED Touch', 'HPP-SPECTRE14', 'A04', 'Khu Laptop Ultrabook', 1, 1, '5CD3290ABC', true),
	('1e4d7884-2e01-490e-ab01-7483cb07904b', '9ca061b1-1e65-4a9d-a2ac-73d0e844760b', '07777777-7777-7777-7777-777777777777', 'LG C3 65-inch OLED 4K Smart TV', 'LG-65C3-OLED', 'B01', 'Khu Tivi Màn Hình Lớn', 2, 2, 'LG65-OLED-VN981', true),
	('c96a87ec-12b0-4647-8840-4eac24e86722', '9ca061b1-1e65-4a9d-a2ac-73d0e844760b', '4f04c363-e945-4b3b-9d3f-8b8462ff654a', 'Ampli Receiver Denon AVR-X2800H 7.2ch', 'DEN-AVR-X2800H', 'B03', 'Khu Dàn Âm Thanh', 1, 0, NULL, false),
	('2dccb669-dab3-4dd4-a60b-4f3f32e7bb6a', 'e355765b-30e1-4a19-9413-20f50e340c78', '26262626-2626-2626-2626-262626262626', 'SteelSeries Arctis Nova Pro Wireless', 'STEEL-NOVA-PRO', 'C01', 'Khu Phụ Kiện Gaming', 3, 0, NULL, false),
	('cad17dfe-6b79-4949-902c-62ca03c27690', 'e355765b-30e1-4a19-9413-20f50e340c78', '12121212-1212-1212-1212-121212121212', 'Logitech MX Master 3S Mouse', 'LOGI-MXM3S', 'C02', 'Khu Chuột & Phím Văn Phòng', 5, 0, NULL, false),
	('6d13cb65-012b-4c00-924e-958a1f676e43', 'b314492c-d3ad-46aa-9564-0de1cdc1491b', '18181818-1818-1818-1818-181818181818', 'Fujifilm X-T5 Mirrorless Camera Body', 'FUJI-XT5-BODY', 'B04', 'Khu Máy Ảnh Kỹ Thuật Số', 1, 1, 'FUJI-XT5-998821', true),
	('56b2aace-74ca-4cfb-a945-79e6d8dd90d0', '1a0d98b5-8c98-44bb-a005-411ec44291d9', '13131313-1313-1313-1313-131313131313', 'ASUS ROG Swift PG32UCDM 32-inch 4K OLED', 'MON-ROG-PG32', 'A03', 'Khu Màn Hình Chuyên Dụng', 1, 0, NULL, false),
	('cf15431f-dae8-4497-92b3-c6e0cf4f123a', 'd3258f07-2857-49c6-9587-1f5afe998604', '06106432-ac24-40a0-beec-21042ac7561f', 'Ổ cứng SSD M.2 NVMe Samsung 990 PRO 2TB', 'SAM-990PRO-2TB', 'D02', 'Khu Mật Độ Cao', 1, 1, '', true);


--
-- Data for Name: pick_lists; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.pick_lists VALUES
	('5ccd254d-32b5-4827-b505-9fb5b1387b77', '1844ebd1-53b9-455b-ba0a-f1ddd12975b4', 'ORD-20261119-001', 'Nguyễn Thành An (Nhân viên Line A)', 'COMPLETED', '2026-11-18 17:04:33.772', '2026-11-18 17:34:33.772', '2026-11-18 17:04:33.772', '2026-11-19 11:04:33.777'),
	('d1d2baa6-4b65-4322-8119-b2cd6657d10b', '607f29e5-3193-4b39-8629-e89b720f69fe', 'ORD-20261119-002', 'Nguyễn Thành An (Nhân viên Line A)', 'COMPLETED', '2026-11-19 03:04:33.772', '2026-11-19 03:34:33.772', '2026-11-19 03:04:33.772', '2026-11-19 11:04:33.782'),
	('9ca061b1-1e65-4a9d-a2ac-73d0e844760b', 'bbb6a19a-af72-479a-a775-4a69a8d49084', 'ORD-20261119-003', 'Nguyễn Thành An (Nhân viên Line A)', 'IN_PROGRESS', '2026-11-19 06:04:33.772', NULL, '2026-11-19 06:04:33.772', '2026-11-19 11:04:33.785'),
	('e355765b-30e1-4a19-9413-20f50e340c78', 'ebb835b2-efe8-41a5-b7e6-794619b2d5f4', 'ORD-20261119-004', 'Nguyễn Thành An (Nhân viên Line A)', 'PENDING', NULL, NULL, '2026-11-19 09:04:33.772', '2026-11-19 11:04:33.789'),
	('b314492c-d3ad-46aa-9564-0de1cdc1491b', '7fa9179c-d196-4246-be0a-f6006c226990', 'ORD-20261119-005', 'Nguyễn Thành An (Nhân viên Line A)', 'COMPLETED', '2026-11-18 07:04:33.772', '2026-11-18 07:34:33.772', '2026-11-18 07:04:33.772', '2026-11-19 11:04:33.792'),
	('1a0d98b5-8c98-44bb-a005-411ec44291d9', 'a821a7ad-e7b3-4cc4-894c-1bd0a6b0c989', 'ORD-20261119-006', 'Nguyễn Thành An (Nhân viên Line A)', 'PENDING', NULL, NULL, '2026-11-19 10:04:33.772', '2026-11-19 11:04:33.795'),
	('d3258f07-2857-49c6-9587-1f5afe998604', '47a6dc96-4472-495b-87ba-449b8d025d1a', 'ORD-20261210-009', 'Đội Soạn Hàng Tiêu Chuẩn', 'COMPLETED', NULL, '2026-12-10 21:00:12.555', '2026-12-10 20:59:34.469257', '2026-12-10 21:00:12.562243');


--
-- Name: order_items PK_005269d8574e6fac0493715c308; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_items
    ADD CONSTRAINT "PK_005269d8574e6fac0493715c308" PRIMARY KEY (id);


--
-- Name: orders PK_710e2d4957aa5878dfe94e4ac2f; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT "PK_710e2d4957aa5878dfe94e4ac2f" PRIMARY KEY (id);


--
-- Name: pick_list_items PK_9dcc76a43d958a92f4471eb4b32; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pick_list_items
    ADD CONSTRAINT "PK_9dcc76a43d958a92f4471eb4b32" PRIMARY KEY (id);


--
-- Name: pick_lists PK_b2f47c787eadd2d040726f21f83; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pick_lists
    ADD CONSTRAINT "PK_b2f47c787eadd2d040726f21f83" PRIMARY KEY (id);


--
-- Name: orders UQ_59b0c3b34ea0fa5562342f24143; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT "UQ_59b0c3b34ea0fa5562342f24143" UNIQUE ("orderNumber");


--
-- Name: pick_list_items FK_831da2a83aafbe4eb3c6de80567; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pick_list_items
    ADD CONSTRAINT "FK_831da2a83aafbe4eb3c6de80567" FOREIGN KEY ("pickListId") REFERENCES public.pick_lists(id) ON DELETE CASCADE;


--
-- Name: order_items FK_f1d359a55923bb45b057fbdab0d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.order_items
    ADD CONSTRAINT "FK_f1d359a55923bb45b057fbdab0d" FOREIGN KEY ("orderId") REFERENCES public.orders(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--


