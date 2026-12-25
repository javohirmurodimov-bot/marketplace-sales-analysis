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
