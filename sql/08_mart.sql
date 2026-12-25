-- 08_mart.sql: Power BI uchun tahlil qatlami (upgrade TZ, 4-bo'lim).
-- mart faqat VIEW lardan iborat, jadval nusxasi emas: tozalash o'zgarsa, mart o'zi yangilanadi.
-- dbo dagi asl jadvallar va dbo.*_clean VIEW lari o'zgartirilmaydi.
-- Mijozning telefon va emaili mart ga olinmaydi (upgrade TZ, 9-qoida).
USE MarketDB;
GO
IF SCHEMA_ID(N'mart') IS NULL EXEC (N'CREATE SCHEMA mart');
GO

-- Fakt: bitta qator = buyurtmadagi bitta mahsulot (2 041 qator)
CREATE OR ALTER VIEW mart.fact_order_items AS
SELECT
    i.order_item_id,
    i.order_id,
    CAST(o.order_date_clean AS DATE)   AS order_date,
    o.customer_id,
    i.product_id,
    p.seller_id,
    o.status,
    o.payment_method,
    o.delivery_type,
    i.quantity,
    i.unit_price,
    i.discount_percent,
    CAST(i.quantity * i.unit_price AS DECIMAL(18,2))                AS gross_amount,     -- chegirmagacha
    CAST(i.quantity * i.unit_price - i.line_total AS DECIMAL(18,2)) AS discount_amount,  -- chegirma summasi
    i.line_total
FROM dbo.order_items_clean AS i
JOIN dbo.orders_clean      AS o ON o.order_id = i.order_id
JOIN dbo.products_clean    AS p ON p.product_id = i.product_id;
GO

-- Fakt: bitta qator = bitta buyurtma (1 200 qator). Mediana va chek taqsimoti uchun
CREATE OR ALTER VIEW mart.fact_orders AS
SELECT
    o.order_id,
    CAST(o.order_date_clean AS DATE) AS order_date,
    o.customer_id,
    o.status,
    o.payment_method,
    o.delivery_type,
    i.items_count,
    i.sellers_count,
    i.order_total
FROM dbo.orders_clean AS o
JOIN (
    SELECT
        oi.order_id,
        COUNT(*)                     AS items_count,    -- buyurtmadagi mahsulot qatorlari
        COUNT(DISTINCT p.seller_id)  AS sellers_count,  -- nechta sotuvchi qatnashgan
        SUM(oi.line_total)           AS order_total
    FROM dbo.order_items_clean AS oi
    JOIN dbo.products_clean    AS p ON p.product_id = oi.product_id
    GROUP BY oi.order_id
) AS i ON i.order_id = o.order_id;
GO

-- O'lcham: mijozlar (320 qator, telefon va email yo'q)
CREATE OR ALTER VIEW mart.dim_customer AS
WITH shahar_hajmi AS (
    -- Har shahardagi yakuniy buyurtmalar (Processing hisobga olinmaydi)
    SELECT c.city, COUNT(DISTINCT o.order_id) AS yakuniy_buyurtmalar
    FROM dbo.customers_clean AS c
    JOIN dbo.orders_clean    AS o ON o.customer_id = c.customer_id
    WHERE o.status <> N'Processing'
    GROUP BY c.city
)
SELECT
    c.customer_id,
    c.full_name,
    c.gender,
    c.city,
    -- Yakuniy buyurtmalari 30 tadan kam shaharlar bitta guruhga birlashtiriladi
    CAST(CASE WHEN ISNULL(s.yakuniy_buyurtmalar, 0) < 30 THEN N'Boshqa shaharlar'
              ELSE c.city END AS NVARCHAR(200)) AS city_group,
    c.registration_date,
    YEAR(c.registration_date) AS registration_year
FROM dbo.customers_clean AS c
LEFT JOIN shahar_hajmi   AS s ON s.city = c.city;
GO

-- O'lcham: mahsulotlar (65 qator)
CREATE OR ALTER VIEW mart.dim_product AS
SELECT product_id, product_name, category, brand, price, seller_id
FROM dbo.products_clean;
GO

-- O'lcham: sotuvchilar (12 qator). Reytingi yo'q sotuvchi NULL qoladi, o'ylab to'ldirilmaydi
CREATE OR ALTER VIEW mart.dim_seller AS
SELECT
    seller_id,
    seller_name,
    city,
    rating,
    CAST(CASE WHEN rating IS NULL THEN N'Reyting yo''q' ELSE N'Bor' END AS NVARCHAR(200)) AS rating_status,
    joined_date
FROM dbo.sellers;
GO

-- Nazorat: kutilgan 2041 / 1200 / 320 / 65 / 12
SELECT N'fact_order_items' AS obyekt, COUNT(*) AS qatorlar FROM mart.fact_order_items
UNION ALL SELECT N'fact_orders',  COUNT(*) FROM mart.fact_orders
UNION ALL SELECT N'dim_customer', COUNT(*) FROM mart.dim_customer
UNION ALL SELECT N'dim_product',  COUNT(*) FROM mart.dim_product
UNION ALL SELECT N'dim_seller',   COUNT(*) FROM mart.dim_seller;
-- Kutilgan: Boshqa shaharlar = Jizzax, Navoiy, Termiz, Buxoro, Nukus
SELECT city_group, COUNT(*) AS mijozlar FROM mart.dim_customer GROUP BY city_group ORDER BY mijozlar DESC;
-- Kutilgan: KPI 1 = 960 020 900.00 (ikkala fakt jadvalidan bir xil)
SELECT
    (SELECT SUM(line_total)  FROM mart.fact_order_items WHERE status = N'Delivered') AS kpi1_items,
    (SELECT SUM(order_total) FROM mart.fact_orders      WHERE status = N'Delivered') AS kpi1_orders;
