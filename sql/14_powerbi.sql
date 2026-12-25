-- 14_powerbi.sql: Power BI 6-sahifadagi "SQL = DAX" tekshiruvi uchun (upgrade TZ, 5-bo'lim va 6-qoida).
-- mart.v_kpi 05_kpi.sql dagi KPI so'rovini aynan takrorlaydi: yangi hisob-kitob yo'q.
-- Power BI shu qiymatlarni DAX o'lchovlari bilan solishtiradi.
USE MarketDB;
GO

CREATE OR ALTER VIEW mart.v_kpi AS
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
    -- KPI 3 uchun: Processing hisobga olinmaydi
    SELECT SUM(IIF(status IN (N'Cancelled', N'Returned'), 1, 0))              AS muvaffaqiyatsiz,
           SUM(IIF(status IN (N'Delivered', N'Cancelled', N'Returned'), 1, 0)) AS yakunlangan
    FROM dbo.orders_clean
)
SELECT 1 AS tartib, CAST(N'Net Revenue (UZS)' AS NVARCHAR(200)) AS kpi_nomi,
       CAST(net_revenue AS DECIMAL(18,2)) AS qiymat
FROM tushum
UNION ALL
SELECT 2, N'AOV (UZS)', CAST(ROUND(net_revenue / buyurtmalar, 0) AS DECIMAL(18,2))
FROM tushum
UNION ALL
SELECT 3, N'Bekor/qaytarish darajasi (%)', CAST(ROUND(muvaffaqiyatsiz * 100.0 / yakunlangan, 2) AS DECIMAL(18,2))
FROM statuslar;
GO

-- Nazorat: v_kpi 05_kpi.sql natijasi bilan bir xil (960 020 900.00 / 1 037 860.00 / 22.01)
SELECT kpi_nomi, qiymat FROM mart.v_kpi ORDER BY tartib;
