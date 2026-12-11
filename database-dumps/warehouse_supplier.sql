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

ALTER TABLE IF EXISTS ONLY public.purchase_order_items DROP CONSTRAINT IF EXISTS "FK_1de7eb246940b05765d2c99a7ec";
ALTER TABLE IF EXISTS ONLY public.supplier_products DROP CONSTRAINT IF EXISTS "FK_1a3ae86a8f5e4d73e016c84b7b5";
ALTER TABLE IF EXISTS ONLY public.suppliers DROP CONSTRAINT IF EXISTS "UQ_6f01a03dcb1aa33822e19534cd6";
ALTER TABLE IF EXISTS ONLY public.purchase_orders DROP CONSTRAINT IF EXISTS "UQ_2e0fc7a6605393a9bd691cdcebe";
ALTER TABLE IF EXISTS ONLY public.purchase_order_items DROP CONSTRAINT IF EXISTS "PK_e8b7568d25c41e3290db596b312";
ALTER TABLE IF EXISTS ONLY public.suppliers DROP CONSTRAINT IF EXISTS "PK_b70ac51766a9e3144f778cfe81e";
ALTER TABLE IF EXISTS ONLY public.supplier_products DROP CONSTRAINT IF EXISTS "PK_651e91706e362ef7393457c347e";
ALTER TABLE IF EXISTS ONLY public.purchase_orders DROP CONSTRAINT IF EXISTS "PK_05148947415204a897e8beb2553";
DROP TABLE IF EXISTS public.suppliers;
DROP TABLE IF EXISTS public.supplier_products;
DROP TABLE IF EXISTS public.purchase_orders;
DROP TABLE IF EXISTS public.purchase_order_items;
DROP TYPE IF EXISTS public.purchase_orders_status_enum;
--
-- Name: uuid-ossp; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA public;


--
-- Name: EXTENSION "uuid-ossp"; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION "uuid-ossp" IS 'generate universally unique identifiers (UUIDs)';


--
-- Name: purchase_orders_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.purchase_orders_status_enum AS ENUM (
    'DRAFT',
    'APPROVED',
    'ORDERED',
    'RECEIVED',
    'CANCELLED'
);


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: purchase_order_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.purchase_order_items (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    "purchaseOrderId" uuid NOT NULL,
    "productId" character varying NOT NULL,
    sku character varying NOT NULL,
    "productName" character varying NOT NULL,
    "requestedQuantity" integer DEFAULT 1 NOT NULL,
    "receivedQuantity" integer DEFAULT 0 NOT NULL,
    "unitPrice" numeric(15,2) DEFAULT '0'::numeric NOT NULL,
    subtotal numeric(15,2) DEFAULT '0'::numeric NOT NULL
);


--
-- Name: purchase_orders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.purchase_orders (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    "poNumber" character varying NOT NULL,
    "supplierId" character varying NOT NULL,
    "supplierName" character varying NOT NULL,
    status public.purchase_orders_status_enum DEFAULT 'DRAFT'::public.purchase_orders_status_enum NOT NULL,
    "totalAmount" numeric(15,2) DEFAULT '0'::numeric NOT NULL,
    "expectedDeliveryDate" timestamp without time zone,
    "actualReceivedDate" timestamp without time zone,
    "receivingDock" character varying DEFAULT 'CỬA 01 - IN (CẢNG A)'::character varying NOT NULL,
    notes character varying,
    "triggerSource" character varying DEFAULT 'MANUAL'::character varying NOT NULL,
    "createdAt" timestamp without time zone DEFAULT now() NOT NULL,
    "updatedAt" timestamp without time zone DEFAULT now() NOT NULL
);


--
-- Name: supplier_products; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.supplier_products (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    "supplierId" uuid NOT NULL,
    "productId" character varying NOT NULL,
    "productSku" character varying NOT NULL,
    "productName" character varying NOT NULL,
    "supplyPrice" numeric(15,2) NOT NULL,
    "leadTimeDays" integer DEFAULT 3 NOT NULL,
    "minOrderQty" integer DEFAULT 5 NOT NULL,
    "isPreferred" boolean DEFAULT true NOT NULL
);


--
-- Name: suppliers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.suppliers (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    code character varying NOT NULL,
    name character varying NOT NULL,
    "contactPerson" character varying,
    phone character varying,
    email character varying,
    address character varying,
    rating numeric(3,1) DEFAULT '5'::numeric NOT NULL,
    "paymentTerms" character varying DEFAULT 'Net 30'::character varying NOT NULL,
    "createdAt" timestamp without time zone DEFAULT now() NOT NULL,
    "updatedAt" timestamp without time zone DEFAULT now() NOT NULL
);


--
-- Data for Name: purchase_order_items; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.purchase_order_items VALUES
	('22d25d5b-b19f-4329-8c0c-320119247789', '99018a5c-7b36-4805-9237-ee019ca949e6', '05555555-5555-5555-5555-555555555555', 'IPAD-M4-11', 'iPad Pro 11-inch M4 Wi-Fi 256GB', 30, 30, 28990000.00, 869700000.00),
	('3df80e2f-6241-44aa-bc5c-41692ca0b756', '99018a5c-7b36-4805-9237-ee019ca949e6', '10101010-1010-1010-1010-101010101010', 'APW-ULTRA2', 'Apple Watch Ultra 2 GPS + Cellular', 20, 20, 21990000.00, 439800000.00),
	('1c0025ef-4885-4652-905b-7cbf250ad2bb', 'eca07d85-40f8-4865-86ed-e5f4a27b3384', '09999999-9999-9999-9999-999999999999', 'SONY-PS5-SLIM', 'Sony PlayStation 5 Console Slim', 40, 0, 13990000.00, 559600000.00),
	('551a17e3-c115-4209-9629-782d23564d1e', 'eca07d85-40f8-4865-86ed-e5f4a27b3384', '4f04c363-e945-4b3b-9d3f-8b8462ff654a', 'DEN-AVR-X2800H', 'Ampli Receiver Denon AVR-X2800H 7.2ch', 10, 0, 21990000.00, 219900000.00),
	('f36d7033-434d-4e43-9ef4-870db3afca96', 'ce3d061b-354a-4d29-82c4-37cb7ec9d2f7', '28282828-2828-2828-2828-282828282828', 'XIAO-NOTE13P-256', 'Xiaomi Redmi Note 13 Pro 8GB/256GB', 50, 50, 6990000.00, 349500000.00),
	('b43c078c-00c8-4708-835e-ed4a790ed453', 'ce3d061b-354a-4d29-82c4-37cb7ec9d2f7', '13131313-1313-1313-1313-131313131313', 'MON-ROG-PG32', 'ASUS ROG Swift PG32UCDM 32-inch 4K OLED', 15, 15, 36990000.00, 554850000.00),
	('fea832a1-1fa2-4c8e-81fb-c20bdbf4b077', 'ed817f5a-543f-495b-ae02-e009633dbf58', '07777777-7777-7777-7777-777777777777', 'LG-65C3-OLED', 'LG C3 65-inch OLED 4K Smart TV', 12, 0, 42990000.00, 515880000.00),
	('e917f713-8a8f-4411-940b-436db05ef864', '01bb13bb-b666-4855-9569-373424571274', '8254cb66-81b2-4677-86aa-4eeaaac856ca', 'LOG-MX-KEYS-S', 'Bàn phím cơ không dây Logitech MX Keys S', 35, 0, 3290000.00, 115150000.00),
	('e90c4f06-b360-4eb8-afe5-0d7a2d5c8858', '01bb13bb-b666-4855-9569-373424571274', '06344f7e-adad-4c9f-b4b9-4efd7f386da2', 'RAZ-DEATHADDER-V3', 'Chuột Gaming không dây Razer DeathAdder V3 Pro', 40, 0, 3690000.00, 147600000.00),
	('ffee306d-427a-483a-971e-05baea454f65', 'ce373f23-6e61-4a9b-849c-8c209fae4e21', '27272727-2727-2727-2727-272727272727', 'APW-SE2-40', 'Apple Watch SE 2nd Gen 40mm GPS', 50, 50, 6490000.00, 324500000.00),
	('8f5d6066-ed07-470c-8180-d1efe2994d86', 'ce373f23-6e61-4a9b-849c-8c209fae4e21', '05555555-5555-5555-5555-555555555555', 'IPAD-M4-11', 'iPad Pro 11-inch M4 Wi-Fi 256GB', 25, 25, 28990000.00, 724750000.00),
	('dd402760-63b9-4511-80e6-fc2c0957c0a6', '79643bbe-79f3-477f-bc33-066053bd966e', 'e52fa68e-0a56-4def-876b-9d059d6e36b8', 'TEST', 'test', 10, 10, 90000.00, 900000.00),
	('fd390cde-de95-41ca-bb93-e12166c931d6', 'ae4ab746-edf6-4b37-95b5-32b430ffaf82', 'e52fa68e-0a56-4def-876b-9d059d6e36b8', 'TEST', 'test', 10, 10, 90000.00, 900000.00);


--
-- Data for Name: purchase_orders; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.purchase_orders VALUES
	('99018a5c-7b36-4805-9237-ee019ca949e6', 'PO-20261118-001', 'ce26afb6-e0c5-4ce8-8b0f-b1b1806801d6', 'Công ty TNHH Apple Việt Nam', 'RECEIVED', 1309500000.00, NULL, '2026-11-18 11:04:33.744', 'CỬA 01 - IN (CẢNG A)', 'Đơn nhập hàng thông minh theo đề xuất AI ROP/EOQ. Đã hoàn tất kiểm tra quy cách & serial IMEI.', 'AI_AUTO_SUGGESTION', '2026-11-17 11:04:33.744', '2026-11-19 11:04:33.744'),
	('ce3d061b-354a-4d29-82c4-37cb7ec9d2f7', 'PO-20261119-003', '5e435f9b-dd59-499d-9fa0-2bdaa5b67d5d', 'Công ty Điện tử Samsung Vina', 'RECEIVED', 904350000.00, NULL, '2026-11-19 08:04:33.744', 'CỬA 01 - IN (CẢNG B)', 'Nhập bổ sung khẩn cấp theo yêu cầu chuỗi siêu thị Điện Máy Xanh miền Nam.', 'MANUAL', '2026-11-18 15:04:33.744', '2026-11-19 11:04:33.761'),
	('ed817f5a-543f-495b-ae02-e009633dbf58', 'PO-20261119-004', 'f3ea1fa2-3488-4e04-a0b6-61d9219bf7c7', 'LG Electronics Việt Nam Hải Phòng', 'ORDERED', 515880000.00, '2026-11-21 11:04:33.744', NULL, 'CỬA 01 - IN (CẢNG A)', 'Đơn mua dự báo nhu cầu kích cầu Smart TV cuối tuần.', 'AI_AUTO_SUGGESTION', '2026-11-19 05:04:33.744', '2026-11-19 11:04:33.763'),
	('ce373f23-6e61-4a9b-849c-8c209fae4e21', 'PO-20261117-006', 'ce26afb6-e0c5-4ce8-8b0f-b1b1806801d6', 'Công ty TNHH Apple Việt Nam', 'RECEIVED', 1049250000.00, NULL, '2026-11-16 11:04:33.744', 'CỬA 01 - IN (CẢNG A)', 'Lô hàng phụ kiện Apple & tai nghe nhập khẩu chính ngạch.', 'AI_AUTO_SUGGESTION', '2026-11-15 11:04:33.744', '2026-11-19 11:04:33.766'),
	('eca07d85-40f8-4865-86ed-e5f4a27b3384', 'PO-20261119-002', 'b0ffcc55-c22b-4320-be61-e31a14a6ea6a', 'Sony Electronics Việt Nam', 'RECEIVED', 779500000.00, '2026-11-20 11:04:33.744', '2026-11-19 15:12:21.906', 'CỬA 01 - IN (CẢNG A)', 'Lô hàng phục vụ mùa mua sắm cuối năm, giao hàng bằng xe tải chuyên dụng có seal niêm phong.', 'AI_AUTO_SUGGESTION', '2026-11-18 23:04:33.744', '2026-11-19 15:12:21.929545'),
	('01bb13bb-b666-4855-9569-373424571274', 'PO-20261119-005', '23a523dc-3eda-4045-955e-944dc3b8a0d0', 'Xiaomi Technology Việt Nam', 'RECEIVED', 262750000.00, NULL, '2026-11-25 21:22:08.766', 'CỬA 01 - IN (CẢNG A)', 'Đơn nháp phòng thu mua đang đàm phán chính sách chiết khấu thêm 3% cho lô phụ kiện.', 'MANUAL', '2026-11-19 09:04:33.744', '2026-11-25 21:22:08.782042'),
	('79643bbe-79f3-477f-bc33-066053bd966e', 'PO-20261127-009', '23a523dc-3eda-4045-955e-944dc3b8a0d0', 'Xiaomi Technology Việt Nam', 'RECEIVED', 900000.00, '2026-11-30 21:09:41.228', '2026-11-27 21:10:45.065', 'CỬA 01 - IN (CẢNG A)', 'Đơn nhập hàng chính ngạch từ đối tác Xiaomi Technology Việt Nam', 'MANUAL', '2026-11-27 21:09:41.23839', '2026-11-27 21:10:45.078018'),
	('ae4ab746-edf6-4b37-95b5-32b430ffaf82', 'PO-20261127-010', '23a523dc-3eda-4045-955e-944dc3b8a0d0', 'Xiaomi Technology Việt Nam', 'RECEIVED', 900000.00, '2026-11-30 21:10:31.01', '2026-11-27 21:10:58.581', 'CỬA 01 - IN (CẢNG A)', 'Đơn nhập hàng chính ngạch từ đối tác Xiaomi Technology Việt Nam', 'MANUAL', '2026-11-27 21:10:31.008877', '2026-11-27 21:10:58.586075');


--
-- Data for Name: supplier_products; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.supplier_products VALUES
	('11e62e69-5247-4a2f-8396-f72ecfc15f85', 'fafecb4f-ec92-455d-be23-421d3258c2f7', '6fdd1f84-b4c2-49a7-b5d7-5108eddcd484', 'COR-RM1000X', 'Nguồn máy tính Corsair RM1000x 1000W 80 Plus Gold', 3517500.00, 3, 5, true),
	('c3925cdb-f251-467d-a9f2-d86320aae824', '5e435f9b-dd59-499d-9fa0-2bdaa5b67d5d', '06106432-ac24-40a0-beec-21042ac7561f', 'SAM-990PRO-2TB', 'Ổ cứng SSD M.2 NVMe Samsung 990 PRO 2TB', 4117500.00, 3, 5, true),
	('0bbb3ff0-532f-41dd-9dfc-66d4ac76c508', 'fafecb4f-ec92-455d-be23-421d3258c2f7', 'f8916439-aca0-45df-a7c9-6cecca798fa9', 'COR-DDR5-64GB', 'Bộ nhớ RAM Corsair Vengeance RGB DDR5 64GB (2x32GB)', 4717500.00, 3, 5, true),
	('f7450c74-4f67-4bc5-8559-4ca88f210cc5', 'fafecb4f-ec92-455d-be23-421d3258c2f7', '1ad01023-a723-4051-b723-b5b1ce733607', 'MSI-RTX4090-SUP', 'Card màn hình MSI GeForce RTX 4090 SUPRIM X 24G', 42742500.00, 3, 5, true),
	('5db88aa3-6850-4a6c-8e5b-b7f229b1f9df', '577fe71d-479a-4c0b-a668-ad2729e06740', '5a5c916f-3877-47c3-8e88-e5c1c34cbc1f', 'ASU-Z790-HERO', 'Bo mạch chủ ASUS ROG MAXIMUS Z790 HERO', 14242500.00, 3, 5, true),
	('db7f818b-674d-488c-ae68-7b29922a3e9e', 'fafecb4f-ec92-455d-be23-421d3258c2f7', '4d89d3ec-da5c-4679-a129-f49f8b1b1c24', 'AMD-R9-7950X3D', 'Vi xử lý AMD Ryzen 9 7950X3D 16 nhân 32 luồng', 12367500.00, 3, 5, true),
	('9d4d8606-a170-46f7-ad5d-c853f78540a5', 'fafecb4f-ec92-455d-be23-421d3258c2f7', '138c820b-54f6-41a6-bebf-6b8908cf036f', 'INT-I9-14900K', 'Vi xử lý Intel Core i9-14900K 24 nhân 32 luồng', 11242500.00, 3, 5, true),
	('3f83bdc5-e191-4c88-addd-2dd3f23db8c7', '5e435f9b-dd59-499d-9fa0-2bdaa5b67d5d', 'b94577dc-467b-40b0-933e-1216aaa58bfa', 'SAM-T7-SHIELD-2TB', 'Ổ cứng di động SSD Samsung T7 Shield 2TB', 3667500.00, 3, 5, true),
	('4c4af77f-b710-460a-9c70-18cbd14567d1', '27dcec18-5898-4cbc-a648-bd662914b2a9', 'ffc548ec-a50a-41fb-adc3-a348598bf749', 'GAR-FENIX7X-PRO', 'Đồng hồ Garmin Fenix 7X Pro Sapphire Solar', 17992500.00, 3, 5, true),
	('7fae8d1a-7635-4a56-9ebb-3463b1d69c5a', 'ce26afb6-e0c5-4ce8-8b0f-b1b1806801d6', '805121c6-0079-47ed-a04c-875d9984aaff', 'APP-WATCH-U2', 'Đồng hồ thông minh Apple Watch Ultra 2 GPS + Cellular', 16117500.00, 3, 5, true),
	('fbdd3ecc-f7db-453c-9574-2d5486acb6a5', 'fafecb4f-ec92-455d-be23-421d3258c2f7', '06344f7e-adad-4c9f-b4b9-4efd7f386da2', 'RAZ-DEATHADDER-V3', 'Chuột Gaming không dây Razer DeathAdder V3 Pro', 2767500.00, 3, 5, true),
	('49ef2157-1632-4f31-a63f-886d5746efe5', 'f666ffa8-0360-401e-b711-dd4ba45a524e', '8254cb66-81b2-4677-86aa-4eeaaac856ca', 'LOG-MX-KEYS-S', 'Bàn phím cơ không dây Logitech MX Keys S', 2467500.00, 3, 5, true),
	('f52e7706-9427-486a-9812-7dfe42ed2a50', 'ce26afb6-e0c5-4ce8-8b0f-b1b1806801d6', 'f5d2be74-49ff-4b6d-8d3d-6a1c5051604e', 'APP-AIRPODS-MAX', 'Tai nghe Bluetooth Apple AirPods Max', 9892500.00, 3, 5, true),
	('eb8ac130-66ca-41d6-a064-73a6b6540756', 'a63d27fe-c52d-4723-9095-9f86edb9be60', '6bd835ac-1820-418f-b305-ae393cf159bd', 'BOS-SMS6ZCI49E', 'Máy rửa bát âm tủ Bosch Series 6 SMS6ZCI49E', 20242500.00, 3, 5, true),
	('a6bdd0f0-01d5-47df-837c-fed5396b3b16', 'a63d27fe-c52d-4723-9095-9f86edb9be60', '8fef8d9f-24f4-4d87-a7ef-abebd73f99a0', 'DYS-V15-DETECT', 'Máy hút bụi không dây Dyson V15 Detect Absolute', 14992500.00, 3, 5, true),
	('5a36d42f-6d09-484a-b0c2-50165929e3fd', 'a63d27fe-c52d-4723-9095-9f86edb9be60', '022655d6-ca42-4a3c-91fa-530226870341', 'ROB-S8-MAXV', 'Robot lau nhà tự động Roborock S8 MaxV Ultra', 22492500.00, 3, 5, true),
	('08849afc-af88-4619-b76a-e8cf6bddfaeb', '5e435f9b-dd59-499d-9fa0-2bdaa5b67d5d', '3d394e82-5e08-4981-8f70-c66bdd5a0e7c', 'SAM-DV90T7240BH', 'Máy sấy quần áo Bơm nhiệt Samsung Heatpump 9 kg', 12367500.00, 3, 5, true),
	('949bac43-1b50-4c96-aabb-749d493702ca', 'f3ea1fa2-3488-4e04-a0b6-61d9219bf7c7', '04c28664-2f7e-44f1-b4c8-d6202bc41314', 'LGG-FV1411D4W', 'Máy giặt sấy LG AI DD 11 kg / sấy 7 kg', 11992500.00, 3, 5, true),
	('3c7d4f27-ba3e-434c-ba23-7e8567c743d3', 'a63d27fe-c52d-4723-9095-9f86edb9be60', 'a3135059-4d81-4036-8be9-ea24e0540025', 'ELE-EWF1024P5WB', 'Máy giặt Electrolux Inverter 10 kg cửa trước', 8992500.00, 3, 5, true),
	('266bedb6-43c2-431d-a30c-e3cabbcb3590', 'a63d27fe-c52d-4723-9095-9f86edb9be60', '49154591-7fab-4183-9d44-53d6ef62bb0e', 'ARI-AURES-4500W', 'Máy nước nóng trực tiếp Ariston 4500W Bơm trợ lực', 2617500.00, 3, 5, true),
	('ead5e08e-c91c-4f68-b4be-0c95e7ddcad4', 'a63d27fe-c52d-4723-9095-9f86edb9be60', '6756802d-f100-40d2-850d-984869fb846e', 'SAN-VH-3699A1', 'Tủ đông Sanaky 280L Dàn đồng', 5917500.00, 3, 5, true),
	('e7342ad6-522b-4d6f-b436-7a04e0396c47', 'a63d27fe-c52d-4723-9095-9f86edb9be60', 'fe1bea41-cc36-4e96-a6d1-9fae1e219040', 'SAN-VH-408WL', 'Tủ mát Sanaky 350L Cửa kính tiết kiệm điện', 8242500.00, 3, 5, true),
	('d0c82801-95b8-4a53-8bf4-556db929b127', 'a63d27fe-c52d-4723-9095-9f86edb9be60', '947378a7-9730-4df3-a27a-7ef79c037999', 'HIT-FW690PGV7', 'Tủ lạnh Hitachi Inverter 540L 4 Cửa', 22492500.00, 3, 5, true),
	('0b891c93-98c3-486f-ad90-da8b403b123e', 'f3ea1fa2-3488-4e04-a0b6-61d9219bf7c7', '80a17e0d-10aa-4999-a03b-7f6d86ab549c', 'LGG-INSTAVIEW601', 'Tủ lạnh LG Inverter InstaView Door-in-Door 601L', 32242500.00, 3, 5, true),
	('d0c95d3b-67e1-4b28-a9d1-78dba58d9657', '4e2958e5-fdf3-46f3-a78c-2adc0d84b0b9', '2dddf216-abeb-449f-81e1-fc6ee316f856', 'PAN-NR-BX471', 'Tủ lạnh Panasonic Inverter 417L Ngăn đá dưới', 13867500.00, 3, 5, true),
	('5ea009ce-af9e-4633-be9e-c119d01539d1', '5e435f9b-dd59-499d-9fa0-2bdaa5b67d5d', '60fc5a30-a24a-43b5-8985-e389c2dc6dd7', 'SAM-RS64R5301', 'Tủ lạnh Side by Side Samsung Inverter 648L', 21742500.00, 3, 5, true),
	('c7ecd64d-b75f-47a0-96c6-6dcc9c0350a7', '577fe71d-479a-4c0b-a668-ad2729e06740', '523ffa0e-6249-4a80-9537-ed4677f7cf9d', 'ASU-PROART32', 'Màn hình đồ họa ASUS ProArt 32 inch 4K HDR', 27742500.00, 3, 5, true),
	('25d5e1f4-c92b-4fd0-9456-f673ef0adabc', '27dcec18-5898-4cbc-a648-bd662914b2a9', '4f04c363-e945-4b3b-9d3f-8b8462ff654a', 'DEN-AVR-X2800H', 'Ampli Receiver Denon AVR-X2800H 7.2ch', 16492500.00, 3, 5, true),
	('bc194b97-a6f1-4a62-bfb6-b1d6b5b1cc47', '27dcec18-5898-4cbc-a648-bd662914b2a9', '62f9c2d9-9eeb-4098-a080-b8b61890d855', 'JBL-BAR1000', 'Loa Soundbar JBL Bar 1000 7.1.4ch 880W', 18742500.00, 3, 5, true),
	('0fd6aea6-3202-4481-ad75-80bc7482a60c', '27dcec18-5898-4cbc-a648-bd662914b2a9', 'd0785269-776d-4660-8d38-01262dc875be', 'XGI-HORIZON-4K', 'Máy chiếu thông minh XGIMI Horizon Ultra 4K', 32242500.00, 3, 5, true),
	('c5fcafc3-e014-4f29-a6d0-e27ed14d0474', 'b0ffcc55-c22b-4320-be61-e31a14a6ea6a', 'b9211aea-b100-40ff-aa4e-09266c01fcac', 'SON-65X85L', 'TV Sony Google TV 4K 65 inch KD-65X85L', 20242500.00, 3, 5, true),
	('80dad1ec-76fa-451a-bed4-0c5d4e651ccd', '5e435f9b-dd59-499d-9fa0-2bdaa5b67d5d', 'ad4fa7e4-7f9d-4313-b9e6-49d3a32d5d61', 'SAM-QA75QN85C', 'Smart TV Neo QLED Samsung 4K 75 inch', 44242500.00, 3, 5, true),
	('420b18ad-2778-481a-a0b0-c28fdba1db40', 'f3ea1fa2-3488-4e04-a0b6-61d9219bf7c7', '71d5ba16-ed78-45c5-9ef2-0704a4b3224a', 'LG-OLED65C3', 'Smart TV OLED LG 4K 65 inch OLED65C3PSA', 33742500.00, 3, 5, true),
	('3b63f80c-5c1b-476c-9373-ae40e4a86f0b', 'ce26afb6-e0c5-4ce8-8b0f-b1b1806801d6', 'ebafde27-a493-49b8-b6e9-15fce8a90d8f', 'APP-MAC-STUDIO', 'Mac Studio M2 Ultra 64GB/1TB SSD', 82492500.00, 3, 5, true),
	('95774fef-ca9a-4957-be86-3f29566bd23a', '488ac9fb-e8b0-40ef-b29f-20832893a2ea', 'b3c8a1b6-413d-40e6-b3f8-06f8c2b7c81a', 'HPP-SPECTRE14', 'HP Spectre x360 14 OLED Touch', 35242500.00, 3, 5, true),
	('d8e84d6e-997c-4843-9f83-134992182e3b', 'cf5e7f6f-7e99-4920-85ee-859ad46f7181', '242f0418-d713-4818-bfe4-aee3cf1efaf4', 'ACE-HELIOS16', 'Acer Predator Helios 16 i9/32GB/RTX4080', 47242500.00, 3, 5, true),
	('cf23ac06-fd1b-4eff-952f-5d27f171793a', '54ebe7a0-ed22-43a3-af0b-8869e06b13c1', '37a0d9b6-e6d0-4c57-89b9-a7727cdf75ea', 'LEN-X1-CARB12', 'Lenovo ThinkPad X1 Carbon Gen 12', 41242500.00, 3, 5, true),
	('1cfba039-bdb5-4cd4-8865-cd4187358b93', '2c11ed33-a7a7-4fd5-9178-be3ddbaef175', '88de1da6-65d8-4b2a-9f3f-c6359dba66c2', 'DEL-XPS16-9640', 'Dell XPS 16 9640 Core Ultra 7/32GB/1TB', 51742500.00, 3, 5, true),
	('81c217b4-ca7f-4f91-9e7f-1490fca1e33e', '577fe71d-479a-4c0b-a668-ad2729e06740', 'e062cc17-5272-4682-866f-bbc67aa8d06b', 'ASU-ROG-SCAR18', 'ASUS ROG Strix SCAR 18 i9-14900HX/RTX4090', 86992500.00, 3, 5, true),
	('30e25287-70aa-43f2-a4f3-3ce90facc5a7', 'ce26afb6-e0c5-4ce8-8b0f-b1b1806801d6', 'b20a2ae0-f6ea-4dc0-8c8b-382b06515299', 'APP-MBP16-M3MAX', 'MacBook Pro 16 inch M3 Max 36GB/1TB', 67492500.00, 3, 5, true),
	('7e85edc6-4fff-4cda-9fe3-9d86ff1b1718', '5e435f9b-dd59-499d-9fa0-2bdaa5b67d5d', 'bbc36913-f686-4af0-a172-a1d354e4e776', 'SAM-TAB-S9U', 'Samsung Galaxy Tab S9 Ultra 512GB', 23242500.00, 3, 5, true),
	('7e46151f-0d40-495c-ae61-6c5d5f6a7e55', '27dcec18-5898-4cbc-a648-bd662914b2a9', '862b229b-ecb8-4616-856b-d7abd04eeb20', 'VIV-X100-PRO', 'Vivo X100 Pro 512GB Zeiss', 18742500.00, 3, 5, true),
	('ba11b680-7972-443c-9b49-30c084f12cce', '27dcec18-5898-4cbc-a648-bd662914b2a9', '1bd40311-e829-4f58-a196-9100a4a95211', 'OPP-N3-FLIP', 'OPPO Find N3 Flip 256GB', 17242500.00, 3, 5, true),
	('ef03ba22-35f3-41dd-bb0f-64f4e3a70ffe', '23a523dc-3eda-4045-955e-944dc3b8a0d0', '4650a484-1306-4310-a325-31809f112f5b', 'XIA-14U-512', 'Xiaomi 14 Ultra 512GB Leica', 24742500.00, 3, 5, true),
	('eb9b2093-8d42-4a7b-b94e-7e2c34e2e997', 'ce26afb6-e0c5-4ce8-8b0f-b1b1806801d6', 'adbc23e1-201e-4464-82f1-18a7a14f21b3', 'APP-IPAD-M4-256', 'iPad Pro M4 11 inch 256GB Wi-Fi', 21742500.00, 3, 5, true),
	('c4723cc1-c71f-4df4-b739-8f434e92f022', 'ce26afb6-e0c5-4ce8-8b0f-b1b1806801d6', '08f0a72e-627b-49f2-a9de-61e9eda1412f', 'APP-IP15PM-256', 'iPhone 15 Pro Max 256GB VN/A', 26242500.00, 3, 5, true),
	('5179cb8f-8464-452e-82d9-8a5319aa6764', 'fafecb4f-ec92-455d-be23-421d3258c2f7', '30303030-3030-3030-3030-303030303030', 'BLUE-YETI-USB', 'Blue Yeti USB Condenser Microphone', 2617500.00, 3, 5, true),
	('03431559-2a7d-495f-a918-d9d29cd3587a', '23a523dc-3eda-4045-955e-944dc3b8a0d0', '28282828-2828-2828-2828-282828282828', 'XIAO-NOTE13P-256', 'Xiaomi Redmi Note 13 Pro 8GB/256GB', 5242500.00, 3, 5, true),
	('d4d29daa-4132-4689-a5a5-facf78187629', 'ce26afb6-e0c5-4ce8-8b0f-b1b1806801d6', '27272727-2727-2727-2727-272727272727', 'APW-SE2-40', 'Apple Watch SE 2nd Gen 40mm GPS', 4867500.00, 3, 5, true),
	('f1550583-d3c7-4ec1-afa2-c682d7eecc4d', 'fafecb4f-ec92-455d-be23-421d3258c2f7', '26262626-2626-2626-2626-262626262626', 'STEEL-NOVA-PRO', 'SteelSeries Arctis Nova Pro Wireless', 7117500.00, 3, 5, true),
	('b4c438e7-3bfd-4e88-a2cb-75b9f70bad9b', 'fafecb4f-ec92-455d-be23-421d3258c2f7', '25252525-2525-2525-2525-252525252525', 'ELGATO-SD-MK2', 'Elgato Stream Deck MK.2 Black', 2917500.00, 3, 5, true),
	('32fc3210-8c89-4173-801f-d654cbed93fd', 'fafecb4f-ec92-455d-be23-421d3258c2f7', '23232323-2323-2323-2323-232323232323', 'RAM-COR-DDR5-32', 'Corsair Vengeance RGB 32GB DDR5 6000MHz', 2467500.00, 3, 5, true),
	('de6adb40-1678-405f-8be9-1b228043858b', '27dcec18-5898-4cbc-a648-bd662914b2a9', '21212121-2121-2121-2121-212121212121', 'KINDLE-PW5-16', 'Kindle Paperwhite 5 16GB Black', 2992500.00, 3, 5, true),
	('16a38037-0167-49dd-a7f2-5ae50d1904e8', '27dcec18-5898-4cbc-a648-bd662914b2a9', '19191919-1919-1919-1919-191919191919', 'DJI-MINI4-PRO', 'DJI Mini 4 Pro Fly More Combo', 19717500.00, 3, 5, true),
	('03a76731-7132-4b16-ba0c-beb9693694f8', '27dcec18-5898-4cbc-a648-bd662914b2a9', '18181818-1818-1818-1818-181818181818', 'FUJI-XT5-BODY', 'Fujifilm X-T5 Mirrorless Camera Body', 32992500.00, 3, 5, true),
	('b62fd07b-60b6-4a54-a2ef-98943d3d0667', '27dcec18-5898-4cbc-a648-bd662914b2a9', '17171717-1717-1717-1717-171717171717', 'GOPRO-HERO12', 'GoPro HERO12 Black Action Camera', 7867500.00, 3, 5, true),
	('5e231d8a-a1b4-47df-a2a0-f99803213d42', '27dcec18-5898-4cbc-a648-bd662914b2a9', '16161616-1616-1616-1616-161616161616', 'NIN-SWITCH-OLED', 'Nintendo Switch OLED Console', 6367500.00, 3, 5, true),
	('2892ecb9-45ef-4902-9477-3a36f0ec960c', '27dcec18-5898-4cbc-a648-bd662914b2a9', '15151515-1515-1515-1515-151515151515', 'JBL-CHARGE5', 'JBL Charge 5 Portable Speaker', 2992500.00, 3, 5, true),
	('d9821bc6-b22d-4ab5-851b-f1c626a81881', '27dcec18-5898-4cbc-a648-bd662914b2a9', '14141414-1414-1414-1414-141414141414', 'BOSE-QC-EARII', 'Bose QuietComfort Earbuds II', 4942500.00, 3, 5, true),
	('57b021a6-51cb-4b76-9baa-6e341f619e72', '577fe71d-479a-4c0b-a668-ad2729e06740', '13131313-1313-1313-1313-131313131313', 'MON-ROG-PG32', 'ASUS ROG Swift PG32UCDM 32-inch 4K OLED', 27742500.00, 3, 5, true),
	('14ce4113-3b82-4a79-bdad-4aaabb77337a', 'f666ffa8-0360-401e-b711-dd4ba45a524e', '12121212-1212-1212-1212-121212121212', 'LOGI-MXM3S', 'Logitech MX Master 3S Mouse', 1867500.00, 3, 5, true),
	('442e389d-a5d0-4c64-8289-2eb377345da7', 'fafecb4f-ec92-455d-be23-421d3258c2f7', '11111111-1112-1111-1111-111111111111', 'KEY-K2-V2', 'Keychron K2 V2 Wireless Keyboard', 1417500.00, 3, 5, true),
	('02f186f9-2aa3-4df5-b136-9d7c7ad5e869', 'ce26afb6-e0c5-4ce8-8b0f-b1b1806801d6', '10101010-1010-1010-1010-101010101010', 'APW-ULTRA2', 'Apple Watch Ultra 2 GPS + Cellular', 16492500.00, 3, 5, true),
	('97d58a87-69b9-4fcc-8bf8-8a69201d5ec3', 'b0ffcc55-c22b-4320-be61-e31a14a6ea6a', '09999999-9999-9999-9999-999999999999', 'SONY-PS5-SLIM', 'Sony PlayStation 5 Console Slim', 10492500.00, 3, 5, true),
	('1336d9d3-587e-4e3a-b71c-f786a164632f', 'fafecb4f-ec92-455d-be23-421d3258c2f7', '08888888-8888-8888-8888-888888888888', 'VGA-RTX4090-FE', 'NVIDIA GeForce RTX 4090 24GB Founders Edition', 39367500.00, 3, 5, true),
	('8f75bb15-9813-488d-9a96-09129eb007e4', 'f3ea1fa2-3488-4e04-a0b6-61d9219bf7c7', '07777777-7777-7777-7777-777777777777', 'LG-65C3-OLED', 'LG C3 65-inch OLED 4K Smart TV', 32242500.00, 3, 5, true),
	('e670dd90-dc25-4e0b-927d-f3544c49a3d3', 'b0ffcc55-c22b-4320-be61-e31a14a6ea6a', '06666666-6666-6666-6666-666666666666', 'SONY-WH1000XM5', 'Sony WH-1000XM5 Wireless Headphones', 5617500.00, 3, 5, true),
	('5cd81be4-8044-469b-b892-faecb5a08feb', 'ce26afb6-e0c5-4ce8-8b0f-b1b1806801d6', '05555555-5555-5555-5555-555555555555', 'IPAD-M4-11', 'iPad Pro 11-inch M4 Wi-Fi 256GB', 21742500.00, 3, 5, true),
	('5deb4f9e-e704-4fd5-b413-ac2eb6f6a284', '2c11ed33-a7a7-4fd5-9178-be3ddbaef175', '04444444-4444-4444-4444-444444444444', 'DELL-XPS13-9340', 'Dell XPS 13 9340 Intel Core Ultra 7', 35992500.00, 3, 5, true),
	('7fb46c94-5ce0-4700-850d-b830cc061880', 'ce26afb6-e0c5-4ce8-8b0f-b1b1806801d6', '03333333-3333-3333-3333-333333333333', 'MAC-M3P-14', 'MacBook Pro 14-inch M3 Pro 18GB/512GB', 41242500.00, 3, 5, true),
	('55885aa3-fffe-4d8d-901c-29e99c1969a3', '5e435f9b-dd59-499d-9fa0-2bdaa5b67d5d', '02222222-2222-2222-2222-222222222222', 'SAM-S24U-512', 'Samsung Galaxy S24 Ultra 512GB', 28117500.00, 3, 5, true),
	('e1ae5cd0-fcf8-4d87-9eca-30cfeea20eec', 'ce26afb6-e0c5-4ce8-8b0f-b1b1806801d6', '01111111-1111-1111-1111-111111111111', 'IPH-15PM-256', 'Apple iPhone 15 Pro Max 256GB', 26242500.00, 3, 5, true),
	('bdecdab1-b24b-447f-876b-92c86dc4dcb4', 'ce26afb6-e0c5-4ce8-8b0f-b1b1806801d6', '90919f78-8bc2-465d-ab53-174607d9533b', 'TEST', 'test', 120000.00, 3, 5, true);


--
-- Data for Name: suppliers; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.suppliers VALUES
	('ce26afb6-e0c5-4ce8-8b0f-b1b1806801d6', 'SUP-APPLE', 'Công ty TNHH Apple Việt Nam', 'Nguyễn Văn Hùng', '0901234567', 'b2b-vietnam@apple.com', 'Tầng 18, Tòa nhà Deutsches Haus, Q.1, TP. HCM', 4.9, 'Net 30', '2026-11-19 09:59:06.19224', '2026-11-19 09:59:06.19224'),
	('5e435f9b-dd59-499d-9fa0-2bdaa5b67d5d', 'SUP-SAMSUNG', 'Công ty Điện tử Samsung Vina', 'Trần Thị Mai', '0902345678', 'sales.b2b@samsung.com', 'Tòa nhà Bitexco Financial Tower, Q.1, TP. HCM', 4.8, 'Net 30', '2026-11-19 09:59:06.299574', '2026-11-19 09:59:06.299574'),
	('b0ffcc55-c22b-4320-be61-e31a14a6ea6a', 'SUP-SONY', 'Sony Electronics Việt Nam', 'Lê Minh Tuấn', '0903456789', 'enterprise@sony.com.vn', 'Tòa nhà Landmark 81, Q. Bình Thạnh, TP. HCM', 4.7, 'Net 45', '2026-11-19 09:59:06.308481', '2026-11-19 09:59:06.308481'),
	('f3ea1fa2-3488-4e04-a0b6-61d9219bf7c7', 'SUP-LG', 'LG Electronics Việt Nam Hải Phòng', 'Phạm Hải Đăng', '0904567890', 'procurement@lge.vn', 'KCN Tràng Duệ, Huyện An Dương, Hải Phòng', 4.6, 'Net 30', '2026-11-19 09:59:06.319088', '2026-11-19 09:59:06.319088'),
	('23a523dc-3eda-4045-955e-944dc3b8a0d0', 'SUP-XIAOMI', 'Xiaomi Technology Việt Nam', 'Vũ Hoàng Nam', '0905678901', 'distributor@xiaomi.com', 'Tòa nhà Vincom Center, Q.1, TP. HCM', 4.8, 'Net 15', '2026-11-19 09:59:06.328056', '2026-11-19 09:59:06.328056'),
	('577fe71d-479a-4c0b-a668-ad2729e06740', 'SUP-ASUS', 'ASUS Computer Việt Nam', 'Đoàn Quốc Bảo', '0906789012', 'sales.b2b@asus.com.vn', 'Tòa nhà Viettel Complex, Q.10, TP. HCM', 4.8, 'Net 30', '2026-11-19 15:28:14.438422', '2026-11-19 15:28:14.438422'),
	('2c11ed33-a7a7-4fd5-9178-be3ddbaef175', 'SUP-DELL', 'Dell Technologies Việt Nam', 'Hoàng Minh Trí', '0907890123', 'enterprise@dell.com.vn', 'Tòa nhà Saigon Tower, Q.1, TP. HCM', 4.9, 'Net 45', '2026-11-19 15:28:14.492455', '2026-11-19 15:28:14.492455'),
	('488ac9fb-e8b0-40ef-b29f-20832893a2ea', 'SUP-HP', 'HP Inc. Việt Nam', 'Lê Thanh Thảo', '0908901234', 'commercial@hp.com.vn', 'Tòa nhà E-Town Central, Q.4, TP. HCM', 4.7, 'Net 30', '2026-11-19 15:28:14.508632', '2026-11-19 15:28:14.508632'),
	('54ebe7a0-ed22-43a3-af0b-8869e06b13c1', 'SUP-LENOVO', 'Lenovo PC HK Limited Việt Nam', 'Trương Vĩnh Kỳ', '0909012345', 'vn_commercial@lenovo.com', 'Tòa nhà Keangnam Landmark 72, Nam Từ Liêm, Hà Nội', 4.8, 'Net 30', '2026-11-19 15:28:14.525061', '2026-11-19 15:28:14.525061'),
	('f666ffa8-0360-401e-b711-dd4ba45a524e', 'SUP-LOGITECH', 'Logitech International S.A Việt Nam', 'Võ Thành Đạt', '0910123456', 'channel@logitech.com.vn', 'Tầng 12, Tòa nhà mPlaza Saigon, Q.1, TP. HCM', 4.9, 'Net 15', '2026-11-19 15:28:14.540935', '2026-11-19 15:28:14.540935'),
	('4e2958e5-fdf3-46f3-a78c-2adc0d84b0b9', 'SUP-PANASONIC', 'Panasonic Appliances Việt Nam', 'Ngô Quang Khải', '0911234567', 'b2b@panasonic.com.vn', 'KCN Thăng Long, Đông Anh, Hà Nội', 4.7, 'Net 45', '2026-11-19 15:28:14.554769', '2026-11-19 15:28:14.554769'),
	('cf5e7f6f-7e99-4920-85ee-859ad46f7181', 'SUP-ACER', 'Acer Vietnam Co., Ltd', 'Đặng Quốc Huy', '0914567890', 'partner@acer.com.vn', 'Tòa nhà Vincom Đồng Khởi, Q.1, TP. HCM', 4.6, 'Net 30', '2026-11-19 15:28:14.602617', '2026-11-19 15:28:14.602617'),
	('fafecb4f-ec92-455d-be23-421d3258c2f7', 'SUP-DIST-PC', 'NPP Linh Kiện PC & Gaming Gear (Synnex Tech)', 'Nguyễn Hữu Phước', '0915678901', 'b2b-pc@synnextech.vn', 'Tòa nhà CMC Tower, Duy Tân, Cầu Giấy, Hà Nội', 4.8, 'Net 30', '2026-11-25 22:11:59.930164', '2026-11-25 22:11:59.930164'),
	('a63d27fe-c52d-4723-9095-9f86edb9be60', 'SUP-DIST-APPLIANCE', 'NPP Điện Lạnh & Gia Dụng Tổng Hợp (EuroHome)', 'Trần Bích Ngọc', '0916789012', 'supply@eurohome.com.vn', 'KCN Tân Bình, Q. Tân Phú, TP. HCM', 4.8, 'Net 45', '2026-11-25 22:12:00.152811', '2026-11-25 22:12:00.152811'),
	('27dcec18-5898-4cbc-a648-bd662914b2a9', 'SUP-DIST-DIGITAL', 'NPP Thiết Bị Số, Camera & Âm Thanh (DigiWorld)', 'Bùi Phương Nam', '0917890123', 'distribution@digiworld.com.vn', 'Tòa nhà President Place, Q.1, TP. HCM', 4.9, 'Net 30', '2026-11-25 22:12:00.162897', '2026-11-25 22:12:00.162897');


--
-- Name: purchase_orders PK_05148947415204a897e8beb2553; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT "PK_05148947415204a897e8beb2553" PRIMARY KEY (id);


--
-- Name: supplier_products PK_651e91706e362ef7393457c347e; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_products
    ADD CONSTRAINT "PK_651e91706e362ef7393457c347e" PRIMARY KEY (id);


--
-- Name: suppliers PK_b70ac51766a9e3144f778cfe81e; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suppliers
    ADD CONSTRAINT "PK_b70ac51766a9e3144f778cfe81e" PRIMARY KEY (id);


--
-- Name: purchase_order_items PK_e8b7568d25c41e3290db596b312; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_order_items
    ADD CONSTRAINT "PK_e8b7568d25c41e3290db596b312" PRIMARY KEY (id);


--
-- Name: purchase_orders UQ_2e0fc7a6605393a9bd691cdcebe; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT "UQ_2e0fc7a6605393a9bd691cdcebe" UNIQUE ("poNumber");


--
-- Name: suppliers UQ_6f01a03dcb1aa33822e19534cd6; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suppliers
    ADD CONSTRAINT "UQ_6f01a03dcb1aa33822e19534cd6" UNIQUE (code);


--
-- Name: supplier_products FK_1a3ae86a8f5e4d73e016c84b7b5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_products
    ADD CONSTRAINT "FK_1a3ae86a8f5e4d73e016c84b7b5" FOREIGN KEY ("supplierId") REFERENCES public.suppliers(id) ON DELETE CASCADE;


--
-- Name: purchase_order_items FK_1de7eb246940b05765d2c99a7ec; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_order_items
    ADD CONSTRAINT "FK_1de7eb246940b05765d2c99a7ec" FOREIGN KEY ("purchaseOrderId") REFERENCES public.purchase_orders(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--


