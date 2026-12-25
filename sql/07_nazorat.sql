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
