-- 13_umumiy.sql: umumiy ko'rsatkichlar (upgrade TZ, 6.1-bo'lim; Power BI 1-sahifa).
-- KPI ta'riflari 1-hujjatdagidek: tushum faqat Delivered buyurtmalardan, AOV = KPI 1 / yetkazilgan buyurtmalar.
USE MarketDB;
GO

-- Chek summasi taqsimoti: har bir yetkazilgan buyurtma qaysi oraliqqa tushadi.
-- Pastki chegara oraliqqa kiradi, yuqorisi kirmaydi (masalan, 200 000 so'm "200-500 ming" da).
CREATE OR ALTER VIEW mart.v_order_value_band AS
SELECT
    order_id,
    order_date,
    order_total,
    CAST(CASE WHEN order_total <  200000  THEN N'0-200 ming'
              WHEN order_total <  500000  THEN N'200-500 ming'
              WHEN order_total < 1000000  THEN N'500 ming - 1 mln'
              WHEN order_total < 2000000  THEN N'1-2 mln'
              WHEN order_total < 5000000  THEN N'2-5 mln'
              ELSE N'5 mln dan yuqori' END AS NVARCHAR(200)) AS value_band,
    -- Grafikda oraliqlarni to'g'ri tartibda chiqarish uchun
    CASE WHEN order_total <  200000  THEN 1
         WHEN order_total <  500000  THEN 2
         WHEN order_total < 1000000  THEN 3
         WHEN order_total < 2000000  THEN 4
         WHEN order_total < 5000000  THEN 5
         ELSE 6 END AS band_order
FROM mart.fact_orders
WHERE status = N'Delivered';
GO

-- Oylik dinamika: buyurtmalar, sof tushum, AOV va o'tgan oyga nisbatan o'zgarish
CREATE OR ALTER VIEW mart.v_monthly_summary AS
WITH oylar AS (
    SELECT
        DATEFROMPARTS(YEAR(order_date), MONTH(order_date), 1)        AS month_start,
        COUNT(*)                                                     AS all_orders,
        SUM(IIF(status = N'Processing', 1, 0))                       AS processing_orders,
        SUM(IIF(status = N'Delivered', 1, 0))                        AS delivered_orders,
        SUM(IIF(status = N'Delivered', order_total, 0))              AS net_revenue
    FROM mart.fact_orders
    GROUP BY DATEFROMPARTS(YEAR(order_date), MONTH(order_date), 1)
)
SELECT
    month_start,
    FORMAT(month_start, 'yyyy-MM') AS month_label,
    all_orders,
    processing_orders,
    delivered_orders,
    net_revenue,
    CAST(ROUND(net_revenue / NULLIF(delivered_orders, 0), 0) AS DECIMAL(18,2)) AS aov,
    -- O'tgan oyga nisbatan o'zgarish %; birinchi oyda taqqoslash yo'q (NULL)
    CAST((net_revenue - LAG(net_revenue) OVER (ORDER BY month_start)) * 100.0
         / NULLIF(LAG(net_revenue) OVER (ORDER BY month_start), 0) AS DECIMAL(7,2)) AS revenue_change_pct,
    CAST((delivered_orders - LAG(delivered_orders) OVER (ORDER BY month_start)) * 100.0
         / NULLIF(LAG(delivered_orders) OVER (ORDER BY month_start), 0) AS DECIMAL(7,2)) AS orders_change_pct
FROM oylar;
GO

-- 1. Kartalar: 3 ta KPI, yetkazilgan buyurtmalar, mediana chek
WITH yetkazilgan AS (
    SELECT order_id, order_total FROM mart.fact_orders WHERE status = N'Delivered'
),
mediana AS (
    -- Mediana: buyurtmalarni summa bo'yicha tartiblaganda o'rtadagisi
    SELECT DISTINCT PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY order_total) OVER () AS median_check
    FROM yetkazilgan
)
SELECT
    (SELECT SUM(order_total) FROM yetkazilgan)                                        AS net_revenue,
    (SELECT CAST(ROUND(SUM(order_total) / COUNT(*), 0) AS DECIMAL(18,2)) FROM yetkazilgan) AS aov,
    (SELECT CAST(median_check AS DECIMAL(18,2)) FROM mediana)                         AS mediana_chek,
    (SELECT COUNT(*) FROM yetkazilgan)                                                AS yetkazilgan_buyurtmalar,
    (SELECT CAST(SUM(IIF(status IN (N'Cancelled', N'Returned'), 1, 0)) * 100.0
            / SUM(IIF(status <> N'Processing', 1, 0)) AS DECIMAL(5,2)) FROM mart.fact_orders) AS bekor_foiz;

-- 2. Chek summasi taqsimoti (AOV va mediana bilan solishtirish uchun)
SELECT value_band AS oraliq, COUNT(*) AS buyurtmalar,
       CAST(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS ulush_foiz,
       SUM(order_total) AS sof_tushum
FROM mart.v_order_value_band
GROUP BY value_band, band_order
ORDER BY band_order;

-- 3. Oylik dinamika. Oktyabrda 14 ta buyurtma hali Processing: grafikda buni yozib qo'yamiz
SELECT month_label AS oy, all_orders AS buyurtmalar, processing_orders AS processing,
       delivered_orders AS yetkazilgan, net_revenue AS sof_tushum, aov,
       revenue_change_pct AS tushum_ozgarish_foiz, orders_change_pct AS buyurtma_ozgarish_foiz
FROM mart.v_monthly_summary
ORDER BY month_start;

-- 4. Statuslar, to'lov turi va yetkazish turi (1-sahifa grafiklari uchun)
SELECT status, COUNT(*) AS buyurtmalar FROM mart.fact_orders GROUP BY status ORDER BY buyurtmalar DESC;
SELECT payment_method AS tolov_turi, COUNT(*) AS buyurtmalar,
       SUM(IIF(status = N'Delivered', order_total, 0)) AS sof_tushum
FROM mart.fact_orders GROUP BY payment_method ORDER BY sof_tushum DESC;
SELECT delivery_type AS yetkazish_turi, COUNT(*) AS buyurtmalar,
       SUM(IIF(status = N'Delivered', order_total, 0)) AS sof_tushum
FROM mart.fact_orders GROUP BY delivery_type ORDER BY sof_tushum DESC;
GO

-- Nazorat: hamma qiymat PASS bo'lishi kerak (KPI qiymatlari 05_kpi.sql bilan bir xil)
WITH t AS (
    SELECT N'Oraliqlardagi buyurtmalar = 925' AS tekshiruv,
           CAST(COUNT(*) AS DECIMAL(18,2)) AS natija, CAST(925 AS DECIMAL(18,2)) AS kutilgan FROM mart.v_order_value_band
    UNION ALL SELECT N'Oraliqlar tushumi = KPI 1', SUM(order_total), 960020900 FROM mart.v_order_value_band
    UNION ALL SELECT N'Oylik tushum yig''indisi = KPI 1', SUM(net_revenue), 960020900 FROM mart.v_monthly_summary
    UNION ALL SELECT N'Oylik buyurtmalar yig''indisi = 1200', SUM(all_orders), 1200 FROM mart.v_monthly_summary
    UNION ALL SELECT N'Oylar soni = 10 (yanvar-oktyabr)', COUNT(*), 10 FROM mart.v_monthly_summary
    UNION ALL SELECT N'Processing faqat oktyabrda (14 ta)',
              SUM(IIF(month_label = '2026-10', processing_orders, 0)) - SUM(IIF(month_label <> '2026-10', processing_orders, 0)), 14
              FROM mart.v_monthly_summary
    UNION ALL SELECT N'AOV = KPI 2', CAST(ROUND(SUM(order_total) / COUNT(*), 0) AS DECIMAL(18,2)), 1037860 FROM mart.v_order_value_band
)
SELECT tekshiruv, natija, kutilgan, CASE WHEN natija = kutilgan THEN 'PASS' ELSE 'FAIL' END AS holat FROM t;
