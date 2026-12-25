-- =====================================================================
-- Murodimov_Javoxir_MarketDB.sql
-- MarketDB: ma'lumotlarni tozalash va KPI (T-SQL, SQL Server 2017+)
-- Tartib: import -> tozalash -> KPI -> qo'shimcha -> nazorat
-- Asl dbo jadvallari o'zgarmaydi; tozalash dbo.*_clean VIEW larida.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 01_import.sql
-- ---------------------------------------------------------------------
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

GO

-- ---------------------------------------------------------------------
-- 02_customers.sql
-- ---------------------------------------------------------------------
-- 02_customers.sql: mijozlarni tozalash (C1-C6).
-- Asl dbo.customers o'zgarmaydi, tozalash mantig'i VIEW ichida.
USE MarketDB;
GO
CREATE OR ALTER VIEW dbo.customers_clean AS
WITH takrorsiz AS (
    -- C1: har bir customer_id dan bitta qator (takrorlar aynan bir xil)
    SELECT *, ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY customer_id) AS rn
    FROM dbo.customers
),
tayyor AS (
    SELECT *,
        -- C2: chetki bo'shliqlarni olib tashlash, ketma-ket bo'shliqlarni bittaga tushirish
        REPLACE(REPLACE(REPLACE(TRIM(full_name), ' ', '<>'), '><', ''), '<>', ' ') AS ism,
        -- C3: telefondan bo'shliq, qavs, chiziqcha va + belgisini olib tashlash
        REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(phone, ' ', ''), '(', ''), ')', ''), '-', ''), '+', '') AS raqam
    FROM takrorsiz
    WHERE rn = 1
)
SELECT
    customer_id,
    -- C2: ism va familiyaning birinchi harfi katta (hamma ism 2 so'zdan iborat)
    CAST(
        UPPER(LEFT(ism, 1))
        + LOWER(SUBSTRING(ism, 2, CHARINDEX(' ', ism) - 1))
        + UPPER(SUBSTRING(ism, CHARINDEX(' ', ism) + 1, 1))
        + LOWER(SUBSTRING(ism, CHARINDEX(' ', ism) + 2, 200))
    AS NVARCHAR(200)) AS full_name,
    -- C5: jins bo'sh bo'lsa Noma'lum
    ISNULL(gender, N'Noma''lum') AS gender,
    -- C3: +998XXXXXXXXX, yaroqsiz raqam NULL
    CAST(CASE
        WHEN raqam LIKE '998%' AND LEN(raqam) = 12 THEN '+' + raqam
        WHEN LEN(raqam) = 9 THEN '+998' + raqam
    END AS NVARCHAR(200)) AS phone,
    CAST(CASE
        WHEN raqam IS NULL THEN 'MISSING'
        WHEN (raqam LIKE '998%' AND LEN(raqam) = 12) OR LEN(raqam) = 9 THEN 'OK'
        ELSE 'INVALID'
    END AS NVARCHAR(200)) AS phone_status,
    -- C4: email kichik harfda, bo'shliqsiz; NULL to'ldirilmaydi
    CAST(LOWER(TRIM(email)) AS NVARCHAR(200)) AS email,
    -- C6: 12 ta standart shahar
    CAST(CASE UPPER(TRIM(city))
        WHEN 'TOSHKENT'  THEN N'Toshkent'
        WHEN 'TASHKENT'  THEN N'Toshkent'
        WHEN 'SAMARQAND' THEN N'Samarqand'
        WHEN 'SAMARKAND' THEN N'Samarqand'
        WHEN 'FARG''ONA' THEN N'Farg''ona'
        WHEN 'FARGONA'   THEN N'Farg''ona'
        WHEN 'ANDIJON'   THEN N'Andijon'
        WHEN 'NAMANGAN'  THEN N'Namangan'
        WHEN 'BUXORO'    THEN N'Buxoro'
        WHEN 'QARSHI'    THEN N'Qarshi'
        WHEN 'NUKUS'     THEN N'Nukus'
        WHEN 'URGANCH'   THEN N'Urganch'
        WHEN 'JIZZAX'    THEN N'Jizzax'
        WHEN 'NAVOIY'    THEN N'Navoiy'
        WHEN 'TERMIZ'    THEN N'Termiz'
        ELSE city  -- ro'yxatda yo'q qiymat nazoratda ko'rinib qoladi
    END AS NVARCHAR(200)) AS city,
    registration_date
FROM tayyor;
GO
-- Nazorat: kutilgan 320 qator, 320 xil id
SELECT COUNT(*) AS qatorlar, COUNT(DISTINCT customer_id) AS xil_id FROM dbo.customers_clean;
-- Kutilgan: OK 296, MISSING 13, INVALID 11
SELECT phone_status, COUNT(*) AS soni FROM dbo.customers_clean GROUP BY phone_status ORDER BY soni DESC;
-- Kutilgan: 12 ta shahar
SELECT city, COUNT(*) AS soni FROM dbo.customers_clean GROUP BY city ORDER BY soni DESC;
-- Kutilgan: Ayol, Erkak, Noma'lum
SELECT gender, COUNT(*) AS soni FROM dbo.customers_clean GROUP BY gender ORDER BY soni DESC;

GO

-- ---------------------------------------------------------------------
-- 03_products_items.sql
-- ---------------------------------------------------------------------
-- 03_products_items.sql: mahsulotlar (P1-P3) va buyurtma tarkibini (I1-I3) tozalash.
-- Asl jadvallar o'zgarmaydi, tozalash mantig'i VIEW ichida.
USE MarketDB;
GO
CREATE OR ALTER VIEW dbo.products_clean AS
SELECT
    product_id,
    -- P3: nom boshidagi va oxiridagi bo'shliqlarni olib tashlash
    CAST(TRIM(product_name) AS NVARCHAR(200)) AS product_name,
    -- P1: 8 ta standart kategoriya
    CAST(CASE UPPER(TRIM(category))
        WHEN 'ELEKTRONIKA'     THEN N'Elektronika'
        WHEN 'MAISHIY TEXNIKA' THEN N'Maishiy texnika'
        WHEN 'KIYIM'           THEN N'Kiyim'
        WHEN 'POYABZAL'        THEN N'Poyabzal'
        WHEN 'SPORT'           THEN N'Sport'
        WHEN 'GO''ZALLIK'      THEN N'Go''zallik'
        WHEN 'BOLALAR UCHUN'   THEN N'Bolalar uchun'
        WHEN 'BOLALAR'         THEN N'Bolalar uchun'
        WHEN 'UY-RO''ZG''OR'   THEN N'Uy-ro''zg''or'
        WHEN 'UY-ROZGOR'       THEN N'Uy-ro''zg''or'
        ELSE category  -- ro'yxatda yo'q qiymat nazoratda ko'rinib qoladi
    END AS NVARCHAR(200)) AS category,
    -- P2: brendi yo'q mahsulot Brendsiz
    ISNULL(brand, N'Brendsiz') AS brand,
    price,
    stock_qty,
    seller_id
FROM dbo.products;
GO
CREATE OR ALTER VIEW dbo.order_items_clean AS
WITH toldirilgan AS (
    SELECT
        oi.order_item_id,
        oi.order_id,
        oi.product_id,
        oi.quantity,
        -- I1: narx bo'sh bo'lsa, mahsulot narxi olinadi
        COALESCE(oi.unit_price, p.price) AS unit_price,
        -- I2: chegirma bo'sh bo'lsa 0
        COALESCE(oi.discount_percent, 0) AS discount_percent
    FROM dbo.order_items AS oi
    LEFT JOIN dbo.products AS p ON p.product_id = oi.product_id
)
SELECT
    order_item_id,
    order_id,
    product_id,
    quantity,
    unit_price,
    discount_percent,
    -- I3: qator summasi (chegirma ayirilgan)
    CAST(quantity * unit_price * (1 - discount_percent / 100.0) AS DECIMAL(18,2)) AS line_total
FROM toldirilgan;
GO
-- Nazorat: kutilgan 65 mahsulot, brendda NULL yo'q
SELECT COUNT(*) AS mahsulotlar, SUM(IIF(brand IS NULL, 1, 0)) AS brend_null FROM dbo.products_clean;
-- Kutilgan: 8 ta kategoriya
SELECT category, COUNT(*) AS soni FROM dbo.products_clean GROUP BY category ORDER BY soni DESC;
-- Kutilgan: 2041 qator, NULL yo'q
SELECT COUNT(*) AS qatorlar,
       SUM(IIF(unit_price IS NULL, 1, 0))       AS narx_null,
       SUM(IIF(discount_percent IS NULL, 1, 0)) AS chegirma_null,
       SUM(IIF(line_total IS NULL, 1, 0))       AS summa_null
FROM dbo.order_items_clean;

GO

-- ---------------------------------------------------------------------
-- 04_orders.sql
-- ---------------------------------------------------------------------
-- 04_orders.sql: buyurtmalarni tozalash (O1-O3).
-- Asl dbo.orders o'zgarmaydi, tozalash mantig'i VIEW ichida.
USE MarketDB;
GO
CREATE OR ALTER VIEW dbo.orders_clean AS
SELECT
    order_id,
    customer_id,
    -- O3: asl sana o'zgarmaydi
    order_date,
    -- O3: ikki xil format: 2026-03-14 18:42:10 (style 120) va 14.03.2026 (style 104).
    -- Avval format aniqlanadi: style 120 nuqtali sanani xato o'qiydi (04.01.2026 -> 1-aprel).
    CASE
        WHEN order_date LIKE '[0-3][0-9].[01][0-9].[12][0-9][0-9][0-9]'
            THEN TRY_CONVERT(DATETIME, order_date, 104)
        ELSE TRY_CONVERT(DATETIME, order_date, 120)
    END AS order_date_clean,
    -- O1: faqat 4 ta status (Canceled ham Cancelled ga aylanadi)
    CAST(CASE UPPER(TRIM(status))
        WHEN 'DELIVERED'  THEN N'Delivered'
        WHEN 'CANCELLED'  THEN N'Cancelled'
        WHEN 'CANCELED'   THEN N'Cancelled'
        WHEN 'RETURNED'   THEN N'Returned'
        WHEN 'PROCESSING' THEN N'Processing'
        ELSE status  -- ro'yxatda yo'q qiymat nazoratda ko'rinib qoladi
    END AS NVARCHAR(200)) AS status,
    -- O2: 5 ta to'lov turi, bo'shi Noma'lum
    CAST(CASE UPPER(TRIM(payment_method))
        WHEN 'CLICK'           THEN N'Click'
        WHEN 'PAYME'           THEN N'Payme'
        WHEN 'NAQD (KURYERGA)' THEN N'Naqd (kuryerga)'
        WHEN 'UZUM NASIYA'     THEN N'Uzum Nasiya'
        WHEN 'BANK KARTASI'    THEN N'Bank kartasi'
        ELSE ISNULL(payment_method, N'Noma''lum')
    END AS NVARCHAR(200)) AS payment_method,
    delivery_type
FROM dbo.orders;
GO
-- Nazorat: kutilgan 1200 qator, order_date_clean da NULL yo'q
SELECT COUNT(*) AS qatorlar, SUM(IIF(order_date_clean IS NULL, 1, 0)) AS sana_null FROM dbo.orders_clean;
-- Kutilgan: 4 ta status (Delivered 925, Cancelled 166, Returned 95, Processing 14)
SELECT status, COUNT(*) AS soni FROM dbo.orders_clean GROUP BY status ORDER BY soni DESC;
-- Kutilgan: 6 ta to'lov turi (5 ta standart va Noma'lum 17)
SELECT payment_method, COUNT(*) AS soni FROM dbo.orders_clean GROUP BY payment_method ORDER BY soni DESC;

GO

-- ---------------------------------------------------------------------
-- 05_kpi.sql
-- ---------------------------------------------------------------------
-- 05_kpi.sql: 3 ta asosiy KPI, faqat tozalangan VIEW lardan.
-- Buyurtmalar COUNT(DISTINCT order_id) bilan sanaladi: 1 buyurtmada bir nechta qator bor.
USE MarketDB;
GO
WITH yetkazilgan AS (
    -- KPI 1 va 2 uchun: faqat Delivered buyurtmalarning qatorlari
    SELECT i.order_id, i.line_total
    FROM dbo.order_items_clean AS i
    JOIN dbo.orders_clean AS o ON o.order_id = i.order_id
    WHERE o.status = N'Delivered'
),
tushum AS (
    SELECT SUM(line_total)          AS net_revenue,
           COUNT(DISTINCT order_id) AS buyurtmalar
    FROM yetkazilgan
),
statuslar AS (
    -- KPI 3 uchun: Processing hisobga olinmaydi (hali natija yo'q)
    SELECT SUM(IIF(status IN (N'Cancelled', N'Returned'), 1, 0))              AS muvaffaqiyatsiz,
           SUM(IIF(status IN (N'Delivered', N'Cancelled', N'Returned'), 1, 0)) AS yakunlangan
    FROM dbo.orders_clean
)
-- KPI 1: sof tushum (chegirmadan keyin), so'mda
SELECT N'Net Revenue (UZS)' AS kpi_nomi,
       CAST(net_revenue AS DECIMAL(18,2)) AS qiymat
FROM tushum
UNION ALL
-- KPI 2: o'rtacha chek = KPI 1 / yetkazilgan buyurtmalar soni, butun so'mgacha
SELECT N'AOV (UZS)',
       CAST(ROUND(net_revenue / buyurtmalar, 0) AS DECIMAL(18,2))
FROM tushum
UNION ALL
-- KPI 3: (Cancelled + Returned) / (Delivered + Cancelled + Returned) * 100, 2 xonagacha
SELECT N'Bekor/qaytarish darajasi (%)',
       CAST(ROUND(muvaffaqiyatsiz * 100.0 / yakunlangan, 2) AS DECIMAL(18,2))
FROM statuslar;
GO
-- Nazorat: KPI larni boshqa usulda (line_total siz, formula to'g'ridan-to'g'ri) hisoblash.
-- Natija yuqoridagi bilan aynan bir xil chiqishi kerak.
SELECT
    SUM(i.quantity * i.unit_price * (1 - i.discount_percent / 100.0))       AS net_revenue_2,
    COUNT(DISTINCT i.order_id)                                              AS delivered_buyurtmalar,
    ROUND(SUM(i.quantity * i.unit_price * (1 - i.discount_percent / 100.0))
          / COUNT(DISTINCT i.order_id), 0)                                  AS aov_2
FROM dbo.order_items_clean AS i
JOIN dbo.orders_clean AS o ON o.order_id = i.order_id
WHERE o.status = N'Delivered';

SELECT status, COUNT(*) AS soni FROM dbo.orders_clean GROUP BY status ORDER BY soni DESC;

GO

-- ---------------------------------------------------------------------
-- 06_qoshimcha.sql
-- ---------------------------------------------------------------------
-- 06_qoshimcha.sql: TZ 4.4 qo'shimcha vazifalari (biz uchun shart).
-- Tushumga oid hammasida KPI 1 ta'rifi: faqat Delivered buyurtmalar, line_total yig'indisi.
USE MarketDB;
GO
CREATE OR ALTER VIEW dbo.delivered_items AS
-- Yetkazilgan buyurtmalarning qatorlari, mahsulot va sotuvchi bilan (4.4 dagi 3 ta vazifa shundan oladi)
SELECT
    o.order_id,
    o.order_date_clean,
    i.product_id,
    p.category,
    p.seller_id,
    i.line_total
FROM dbo.order_items_clean AS i
JOIN dbo.orders_clean      AS o ON o.order_id = i.order_id
JOIN dbo.products_clean    AS p ON p.product_id = i.product_id
WHERE o.status = N'Delivered';
GO

-- 1. Oylar bo'yicha sof tushum (order_date_clean dan oy ajratiladi)
SELECT
    FORMAT(order_date_clean, 'yyyy-MM') AS oy,
    COUNT(DISTINCT order_id)            AS buyurtmalar,
    SUM(line_total)                     AS sof_tushum
FROM dbo.delivered_items
GROUP BY FORMAT(order_date_clean, 'yyyy-MM')
ORDER BY oy;

-- 2. Kategoriyalar bo'yicha sof tushum, kamayish tartibida
SELECT
    category                                                    AS kategoriya,
    SUM(line_total)                                             AS sof_tushum,
    CAST(SUM(line_total) * 100.0 / SUM(SUM(line_total)) OVER () AS DECIMAL(5,2)) AS ulush_foiz
FROM dbo.delivered_items
GROUP BY category
ORDER BY sof_tushum DESC;

-- 3. Eng ko'p tushum keltirgan 5 ta sotuvchi (sellers -> products -> order_items -> orders)
SELECT TOP 5
    s.seller_id,
    s.seller_name,
    s.city,
    COUNT(DISTINCT d.order_id) AS buyurtmalar,
    SUM(d.line_total)          AS sof_tushum
FROM dbo.sellers AS s
JOIN dbo.delivered_items AS d ON d.seller_id = s.seller_id
GROUP BY s.seller_id, s.seller_name, s.city
ORDER BY sof_tushum DESC;

-- 4. Hech qachon buyurtma bermagan mijozlar soni (LEFT JOIN, o'ng tomoni NULL)
SELECT COUNT(*) AS buyurtma_bermaganlar
FROM dbo.customers_clean AS c
LEFT JOIN dbo.orders_clean AS o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL;
GO

-- Nazorat: oylar, kategoriyalar va sotuvchilar yig'indisi KPI 1 ga teng (960 020 900.00),
-- buyurtma bergan + bermagan = 320
WITH kpi1 AS (
    SELECT SUM(i.line_total) AS net_revenue
    FROM dbo.order_items_clean AS i
    JOIN dbo.orders_clean AS o ON o.order_id = i.order_id
    WHERE o.status = N'Delivered'
)
SELECT
    (SELECT net_revenue FROM kpi1)                          AS kpi1,
    (SELECT SUM(t) FROM (SELECT SUM(line_total) t FROM dbo.delivered_items
                         GROUP BY FORMAT(order_date_clean, 'yyyy-MM')) x) AS oylar_yigindisi,
    (SELECT SUM(t) FROM (SELECT SUM(line_total) t FROM dbo.delivered_items
                         GROUP BY category) x)              AS kategoriyalar_yigindisi,
    (SELECT SUM(d.line_total) FROM dbo.sellers s
     JOIN dbo.delivered_items d ON d.seller_id = s.seller_id) AS sotuvchilar_yigindisi,
    (SELECT COUNT(DISTINCT customer_id) FROM dbo.orders_clean) AS buyurtma_berganlar,
    (SELECT COUNT(*) FROM dbo.customers_clean c
     WHERE NOT EXISTS (SELECT 1 FROM dbo.orders_clean o WHERE o.customer_id = c.customer_id)) AS bermaganlar;

GO

-- ---------------------------------------------------------------------
-- 07_nazorat.sql
-- ---------------------------------------------------------------------
-- 07_nazorat.sql: TZ dagi barcha nazoratlar bitta jadvalda.
-- Har bir qatorda: nazorat nomi, natija, kutilgan qiymat va holat (PASS/FAIL).
-- Biror narsa o'zgarsa, qayta ishlatib, hech narsa buzilmaganini darhol ko'ramiz.
USE MarketDB;
GO
WITH kpi1 AS (
    SELECT SUM(i.line_total) AS net_revenue
    FROM dbo.order_items_clean AS i
    JOIN dbo.orders_clean AS o ON o.order_id = i.order_id
    WHERE o.status = N'Delivered'
),
nazorat AS (
    -- Import: asl jadvallar qatorlari
    SELECT 1 AS tartib, N'dbo.customers qatorlari' AS nazorat_nomi,
           CAST((SELECT COUNT(*) FROM dbo.customers) AS DECIMAL(18,2)) AS natija, CAST(326 AS DECIMAL(18,2)) AS kutilgan
    UNION ALL SELECT 2, N'dbo.sellers qatorlari',     (SELECT COUNT(*) FROM dbo.sellers), 12
    UNION ALL SELECT 3, N'dbo.products qatorlari',    (SELECT COUNT(*) FROM dbo.products), 65
    UNION ALL SELECT 4, N'dbo.orders qatorlari',      (SELECT COUNT(*) FROM dbo.orders), 1200
    UNION ALL SELECT 5, N'dbo.order_items qatorlari', (SELECT COUNT(*) FROM dbo.order_items), 2041
    -- Tozalash (TZ 4.2 dagi nazorat)
    UNION ALL SELECT 6, N'customers_clean qatorlari', (SELECT COUNT(*) FROM dbo.customers_clean), 320
    UNION ALL SELECT 7, N'customers_clean takroriy customer_id',
              (SELECT COUNT(*) - COUNT(DISTINCT customer_id) FROM dbo.customers_clean), 0
    UNION ALL SELECT 8, N'orders_clean.status turli qiymatlari',
              (SELECT COUNT(DISTINCT status) FROM dbo.orders_clean), 4
    UNION ALL SELECT 9, N'order_items_clean qatorlari', (SELECT COUNT(*) FROM dbo.order_items_clean), 2041
    UNION ALL SELECT 10, N'order_items_clean: unit_price yoki discount_percent NULL',
              (SELECT COUNT(*) FROM dbo.order_items_clean WHERE unit_price IS NULL OR discount_percent IS NULL), 0
    UNION ALL SELECT 11, N'orders_clean.order_date_clean NULL',
              (SELECT COUNT(*) FROM dbo.orders_clean WHERE order_date_clean IS NULL), 0
    UNION ALL SELECT 12, N'products_clean.category turli qiymatlari',
              (SELECT COUNT(DISTINCT category) FROM dbo.products_clean), 8
    -- Qo'shimcha vazifalar: yig'indilar KPI 1 ga teng
    UNION ALL SELECT 13, N'Oylik tushum yig''indisi = KPI 1',
              (SELECT SUM(line_total) FROM dbo.delivered_items), (SELECT net_revenue FROM kpi1)
    UNION ALL SELECT 14, N'Kategoriyalar yig''indisi = KPI 1',
              (SELECT SUM(t) FROM (SELECT SUM(line_total) AS t FROM dbo.delivered_items GROUP BY category) AS x),
              (SELECT net_revenue FROM kpi1)
    UNION ALL SELECT 15, N'Sotuvchilar yig''indisi = KPI 1',
              (SELECT SUM(d.line_total) FROM dbo.sellers AS s JOIN dbo.delivered_items AS d ON d.seller_id = s.seller_id),
              (SELECT net_revenue FROM kpi1)
    UNION ALL SELECT 16, N'Buyurtma bergan + bermagan mijozlar',
              (SELECT COUNT(DISTINCT customer_id) FROM dbo.orders_clean)
              + (SELECT COUNT(*) FROM dbo.customers_clean AS c
                 LEFT JOIN dbo.orders_clean AS o ON o.customer_id = c.customer_id
                 WHERE o.order_id IS NULL), 320
)
SELECT
    nazorat_nomi,
    natija,
    kutilgan,
    CASE WHEN natija = kutilgan THEN 'PASS' ELSE 'FAIL' END AS holat
FROM nazorat
ORDER BY tartib;

GO
