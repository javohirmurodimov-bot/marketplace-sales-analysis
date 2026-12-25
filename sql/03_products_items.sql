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
