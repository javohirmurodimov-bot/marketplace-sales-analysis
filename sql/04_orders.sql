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
