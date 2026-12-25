-- 11_mahsulot.sql: mahsulotlar, chegirma va sotuvchilar tahlili (upgrade TZ, 6.3-bo'lim; Power BI 3-sahifa).
-- Tushum hamma joyda KPI 1 ta'rifi bilan: faqat Delivered buyurtmalar, line_total yig'indisi.
USE MarketDB;
GO

-- ABC: mahsulotlar tushum bo'yicha kamayish tartibida,
-- to'planma ulush 80% gacha A, 95% gacha B, qolgani C
CREATE OR ALTER VIEW mart.v_product_abc AS
WITH tushum AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category,
        p.brand,
        ISNULL(SUM(IIF(f.status = N'Delivered', f.line_total, 0)), 0) AS net_revenue,
        ISNULL(SUM(IIF(f.status = N'Delivered', f.quantity, 0)), 0)   AS units_sold
    FROM mart.dim_product AS p
    LEFT JOIN mart.fact_order_items AS f ON f.product_id = p.product_id
    GROUP BY p.product_id, p.product_name, p.category, p.brand
),
toplanma AS (
    SELECT *,
        ROW_NUMBER() OVER (ORDER BY net_revenue DESC, product_id) AS revenue_rank,
        -- To'planma ulush: shu mahsulotgacha (o'zi bilan) bo'lgan tushum / jami tushum
        CAST(SUM(net_revenue) OVER (ORDER BY net_revenue DESC, product_id
                                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) * 100.0
             / SUM(net_revenue) OVER () AS DECIMAL(5,2)) AS cumulative_share
    FROM tushum
)
SELECT
    product_id,
    product_name,
    category,
    brand,
    net_revenue,
    units_sold,
    revenue_rank,
    cumulative_share,
    CAST(CASE WHEN cumulative_share <= 80 THEN 'A'
              WHEN cumulative_share <= 95 THEN 'B'
              ELSE 'C' END AS NVARCHAR(200)) AS abc_class
FROM toplanma;
GO

-- Sotuvchilar jadvali: tushum, buyurtmalar, AOV, kategoriya, reyting.
-- Bekor % ko'rsatilmaydi: bitta buyurtmada bir nechta sotuvchi bo'ladi (upgrade TZ, 3-bo'lim)
CREATE OR ALTER VIEW mart.v_seller_summary AS
SELECT
    s.seller_id,
    s.seller_name,
    s.city,
    (SELECT MIN(p.category) FROM mart.dim_product AS p WHERE p.seller_id = s.seller_id) AS category,
    s.rating,
    s.rating_status,
    -- Jadvalda ko'rsatish uchun: reyting yoki "Reyting yo'q".
    -- ISNULL natija uzunligini birinchi qiymatdan oladi, shuning uchun ichki CAST ham NVARCHAR(200)
    ISNULL(CAST(s.rating AS NVARCHAR(200)), N'Reyting yo''q') AS rating_text,
    ISNULL(SUM(f.line_total), 0)  AS net_revenue,
    COUNT(DISTINCT f.order_id)    AS delivered_orders,
    -- Sotuvchi AOV: sotuvchi tushumi / u qatnashgan yetkazilgan buyurtmalar
    CAST(ROUND(ISNULL(SUM(f.line_total), 0) / NULLIF(COUNT(DISTINCT f.order_id), 0), 0) AS DECIMAL(18,2)) AS aov
FROM mart.dim_seller AS s
LEFT JOIN mart.fact_order_items AS f ON f.seller_id = s.seller_id AND f.status = N'Delivered'
GROUP BY s.seller_id, s.seller_name, s.city, s.rating, s.rating_status;
GO

-- 1. Kartalar: mahsulotlar, sotuvchilar, A guruhdagi mahsulotlar, chegirmalarga ketgan summa
SELECT
    (SELECT COUNT(*) FROM mart.dim_product)                            AS mahsulotlar,
    (SELECT COUNT(*) FROM mart.dim_seller)                             AS sotuvchilar,
    (SELECT COUNT(*) FROM mart.v_product_abc WHERE abc_class = 'A')    AS a_guruh_mahsulotlar,
    -- Chegirma = gross - net, faqat yetkazilganlar bo'yicha
    (SELECT SUM(discount_amount) FROM mart.fact_order_items WHERE status = N'Delivered') AS chegirma_summasi,
    (SELECT CAST(SUM(discount_amount) * 100.0 / SUM(gross_amount) AS DECIMAL(5,2))
     FROM mart.fact_order_items WHERE status = N'Delivered')           AS chegirma_gross_dan_foiz;

-- 2. Kategoriyalar bo'yicha sof tushum va ulushi
SELECT
    category AS kategoriya,
    SUM(net_revenue) AS sof_tushum,
    CAST(SUM(net_revenue) * 100.0 / SUM(SUM(net_revenue)) OVER () AS DECIMAL(5,2)) AS ulush_foiz
FROM mart.v_product_abc
GROUP BY category
ORDER BY sof_tushum DESC;

-- 3. ABC guruhlari: nechta mahsulot va tushumning qancha qismi
SELECT
    abc_class AS guruh,
    COUNT(*) AS mahsulotlar,
    SUM(net_revenue) AS sof_tushum,
    CAST(SUM(net_revenue) * 100.0 / SUM(SUM(net_revenue)) OVER () AS DECIMAL(5,2)) AS ulush_foiz
FROM mart.v_product_abc
GROUP BY abc_class
ORDER BY abc_class;

-- 4. Top mahsulotlar (tushum bo'yicha 10 ta)
SELECT TOP 10 revenue_rank AS orin, product_name, category, units_sold AS sotilgan_dona,
       net_revenue AS sof_tushum, cumulative_share AS toplanma_ulush, abc_class
FROM mart.v_product_abc
ORDER BY revenue_rank;

-- 5. Chegirma darajasi bo'yicha: qatorlar soni, o'rtacha miqdor va bekor %.
-- Bitta buyurtmada har xil chegirmali qatorlar bo'lgani uchun qator darajasida sanaladi.
-- Processing qatorlari hisobga olinmaydi. Bu kuzatuv, sabab-oqibat emas.
SELECT
    discount_percent AS chegirma_foiz,
    COUNT(*) AS qatorlar,
    CAST(AVG(quantity * 1.0) AS DECIMAL(5,2)) AS ortacha_miqdor,
    CAST(SUM(IIF(status IN (N'Cancelled', N'Returned'), 1, 0)) * 100.0 / COUNT(*) AS DECIMAL(5,2)) AS bekor_foiz
FROM mart.fact_order_items
WHERE status <> N'Processing'
GROUP BY discount_percent
ORDER BY discount_percent;

-- 6. Sotuvchilar jadvali
SELECT seller_name, city, category, rating_text AS reyting, delivered_orders AS buyurtmalar, aov, net_revenue AS sof_tushum
FROM mart.v_seller_summary
ORDER BY net_revenue DESC;
GO

-- Nazorat: hamma qiymat PASS bo'lishi kerak
WITH kpi1 AS (
    SELECT SUM(line_total) AS net_revenue FROM mart.fact_order_items WHERE status = N'Delivered'
),
t AS (
    SELECT N'v_product_abc qatorlari = 65' AS tekshiruv,
           CAST(COUNT(*) AS DECIMAL(18,2)) AS natija, CAST(65 AS DECIMAL(18,2)) AS kutilgan FROM mart.v_product_abc
    UNION ALL SELECT N'Mahsulotlar tushumi yig''indisi = KPI 1', SUM(net_revenue), (SELECT net_revenue FROM kpi1) FROM mart.v_product_abc
    UNION ALL SELECT N'Oxirgi mahsulotning to''planma ulushi = 100', MAX(cumulative_share), 100 FROM mart.v_product_abc
    UNION ALL SELECT N'v_seller_summary qatorlari = 12', COUNT(*), 12 FROM mart.v_seller_summary
    UNION ALL SELECT N'Sotuvchilar tushumi yig''indisi = KPI 1', SUM(net_revenue), (SELECT net_revenue FROM kpi1) FROM mart.v_seller_summary
    UNION ALL SELECT N'Bir nechta kategoriyali sotuvchilar = 0',
              (SELECT COUNT(*) FROM (SELECT seller_id FROM mart.dim_product GROUP BY seller_id
                                     HAVING COUNT(DISTINCT category) > 1) AS x), 0
    UNION ALL SELECT N'Chegirma = gross - net (yetkazilganlar)',
              (SELECT SUM(discount_amount) FROM mart.fact_order_items WHERE status = N'Delivered'),
              (SELECT SUM(gross_amount) - SUM(line_total) FROM mart.fact_order_items WHERE status = N'Delivered')
    UNION ALL SELECT N'"Reyting yo''q" matni to''liq (2 ta sotuvchi)',
              (SELECT COUNT(*) FROM mart.v_seller_summary WHERE rating_text = N'Reyting yo''q'), 2
)
SELECT tekshiruv, natija, kutilgan, CASE WHEN natija = kutilgan THEN 'PASS' ELSE 'FAIL' END AS holat FROM t;
