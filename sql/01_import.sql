-- 01_import.sql: MarketDB bazasi va 5 ta xom jadval (dbo). Asl ma'lumot o'zgartirilmaydi.
-- CSV fayllarni avval C:\Users\Public\marketdb_data\ papkasiga ko'chiring.
--
-- Nega Import Flat File emas, BULK INSERT:
--   1) Import Flat File matn boshidagi bo'sh joylarni jimgina olib tashlaydi (sinab ko'rildi:
--      customers da 8 ta ism va 7 ta email). Bu C2 va C4 xatolarining bir qismini SQL dan
--      oldin yo'qotadi, asl jadval CSV ga mos kelmay qoladi.
--   2) Windows raqam formati vergulli (ru-RU) bo'lsa, wizard '4.5' reytingni decimal ga o'gira olmaydi.
--   BULK INSERT CSV ni o'zgarishsiz yuklaydi. Turlar TZ dagidek: ID INT, price va unit_price
--   DECIMAL(18,2), discount_percent DECIMAL(5,2), order_date VARCHAR(30), matnlar NVARCHAR(200).
IF DB_ID(N'MarketDB') IS NULL CREATE DATABASE MarketDB;
GO
USE MarketDB;
GO
IF OBJECT_ID(N'dbo.customers') IS NULL
CREATE TABLE dbo.customers (
    customer_id INT, full_name NVARCHAR(200), gender NVARCHAR(200), phone NVARCHAR(200),
    email NVARCHAR(200), city NVARCHAR(200), registration_date DATE);
IF OBJECT_ID(N'dbo.sellers') IS NULL
CREATE TABLE dbo.sellers (
    seller_id INT, seller_name NVARCHAR(200), city NVARCHAR(200), rating DECIMAL(3,1), joined_date DATE);
IF OBJECT_ID(N'dbo.products') IS NULL
CREATE TABLE dbo.products (
    product_id INT, product_name NVARCHAR(200), category NVARCHAR(200), brand NVARCHAR(200),
    price DECIMAL(18,2), stock_qty INT, seller_id INT);
IF OBJECT_ID(N'dbo.orders') IS NULL
CREATE TABLE dbo.orders (
    order_id INT, customer_id INT, order_date VARCHAR(30), status NVARCHAR(200),
    payment_method NVARCHAR(200), delivery_type NVARCHAR(200));
IF OBJECT_ID(N'dbo.order_items') IS NULL
CREATE TABLE dbo.order_items (
    order_item_id INT, order_id INT, product_id INT, quantity INT,
    unit_price DECIMAL(18,2), discount_percent DECIMAL(5,2));
GO
IF NOT EXISTS (SELECT 1 FROM dbo.customers)
BULK INSERT dbo.customers FROM 'C:\Users\Public\marketdb_data\customers.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', KEEPNULLS, TABLOCK);
GO
IF NOT EXISTS (SELECT 1 FROM dbo.sellers)
BULK INSERT dbo.sellers FROM 'C:\Users\Public\marketdb_data\sellers.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', KEEPNULLS, TABLOCK);
GO
IF NOT EXISTS (SELECT 1 FROM dbo.products)
BULK INSERT dbo.products FROM 'C:\Users\Public\marketdb_data\products.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', KEEPNULLS, TABLOCK);
GO
IF NOT EXISTS (SELECT 1 FROM dbo.orders)
BULK INSERT dbo.orders FROM 'C:\Users\Public\marketdb_data\orders.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', KEEPNULLS, TABLOCK);
GO
IF NOT EXISTS (SELECT 1 FROM dbo.order_items)
BULK INSERT dbo.order_items FROM 'C:\Users\Public\marketdb_data\order_items.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', KEEPNULLS, TABLOCK);
GO
-- Nazorat: kutilgan 326, 12, 65, 1200, 2041
SELECT 'customers' AS jadval, COUNT(*) AS qatorlar FROM dbo.customers
UNION ALL SELECT 'sellers', COUNT(*) FROM dbo.sellers
UNION ALL SELECT 'products', COUNT(*) FROM dbo.products
UNION ALL SELECT 'orders', COUNT(*) FROM dbo.orders
UNION ALL SELECT 'order_items', COUNT(*) FROM dbo.order_items;
