-- 12_bekor.sql: bekor va qaytarish tahlili (upgrade TZ, 6.4 va 7-bo'lim; Power BI 4 va 5-sahifa).
-- Yakuniy buyurtma = Delivered, Cancelled yoki Returned (Processing hali natijasiz, hisobga olinmaydi).
-- Yo'qotilgan summa = bekor qilingan va qaytarilgan buyurtmalarning line_total yig'indisi.
USE MarketDB;
GO

-- "Pul qayerda yo'qolyapti": 4 ta kesim bo'yicha segmentlar va tasodifiy oraliq (7-bo'lim).
-- Oraliq: p +- 2 * SQRT(p * (1 - p) / n), p = platforma bekor ulushi (KPI 3), n = segmentdagi yakuniy buyurtmalar.
-- Kategoriya kesimida buyurtma o'sha kategoriyadagi mahsuloti bo'lsa sanaladi
-- (bitta buyurtmada bir nechta kategoriya bo'lishi mumkin, shuning uchun yig'indisi 1 186 dan katta).
CREATE OR ALTER VIEW mart.v_loss_segments AS
WITH qatorlar AS (
    SELECT f.order_id, f.status, f.line_total, f.payment_method, f.delivery_type,
           c.city_group, p.category
    FROM mart.fact_order_items AS f
    JOIN mart.dim_customer AS c ON c.customer_id = f.customer_id
    JOIN mart.dim_product  AS p ON p.product_id = f.product_id
    WHERE f.status <> N'Processing'
),
kesimlar AS (
    SELECT N'To''lov turi'   AS kesim, payment_method AS segment, order_id, status, line_total FROM qatorlar
    UNION ALL SELECT N'Yetkazish turi', delivery_type, order_id, status, line_total FROM qatorlar
    UNION ALL SELECT N'Shahar guruhi',  city_group,    order_id, status, line_total FROM qatorlar
    UNION ALL SELECT N'Kategoriya',     category,      order_id, status, line_total FROM qatorlar
),
segmentlar AS (
    SELECT
        kesim,
        segment,
        COUNT(DISTINCT order_id) AS yakuniy_buyurtmalar,
        COUNT(DISTINCT IIF(status IN (N'Cancelled', N'Returned'), order_id, NULL)) AS bekor_buyurtmalar,
        SUM(IIF(status IN (N'Cancelled', N'Returned'), line_total, 0)) AS yoqotilgan_summa
    FROM kesimlar
    GROUP BY kesim, segment
),
platforma AS (
    SELECT SUM(IIF(status IN (N'Cancelled', N'Returned'), 1, 0)) * 1.0 / COUNT(*) AS p
    FROM mart.fact_orders
    WHERE status <> N'Processing'
),
hisob AS (
    SELECT s.*,
        s.bekor_buyurtmalar * 1.0 / s.yakuniy_buyurtmalar           AS bekor_ulush,
        pl.p                                                       AS platforma_ulush,
        2 * SQRT(pl.p * (1 - pl.p) / s.yakuniy_buyurtmalar)        AS oraliq_yarmi
    FROM segmentlar AS s
    CROSS JOIN platforma AS pl
)
SELECT
    kesim,
    segment,
    yakuniy_buyurtmalar,
    bekor_buyurtmalar,
    CAST(bekor_ulush * 100 AS DECIMAL(5,2))                       AS bekor_foiz,
    CAST(platforma_ulush * 100 AS DECIMAL(5,2))                   AS platforma_foiz,
    CAST((platforma_ulush - oraliq_yarmi) * 100 AS DECIMAL(5,2))  AS oraliq_past_foiz,
    CAST((platforma_ulush + oraliq_yarmi) * 100 AS DECIMAL(5,2))  AS oraliq_yuqori_foiz,
    yoqotilgan_summa,
    -- Holat qoidasi (7-bo'lim), shu tartibda tekshiriladi
    CAST(CASE
        WHEN yakuniy_buyurtmalar < 30                         THEN N'Kam ma''lumot'
        WHEN ABS(bekor_ulush - platforma_ulush) > oraliq_yarmi THEN N'Ajralib turadi'
        ELSE N'Tasodifiy oraliqda'
    END AS NVARCHAR(200)) AS holat
FROM hisob;
GO

-- 1. Kartalar: KPI 3, bekor, qaytarilgan, yo'qotilgan summa va mumkin bo'lgan tushumdagi ulushi
SELECT
    SUM(IIF(status = N'Cancelled', 1, 0)) AS bekor_qilingan,
    SUM(IIF(status = N'Returned', 1, 0))  AS qaytarilgan,
    CAST(SUM(IIF(status IN (N'Cancelled', N'Returned'), 1, 0)) * 100.0
         / SUM(IIF(status <> N'Processing', 1, 0)) AS DECIMAL(5,2)) AS kpi3_foiz,
    SUM(IIF(status IN (N'Cancelled', N'Returned'), order_total, 0)) AS yoqotilgan_summa,
    -- Ulush = yo'qotilgan / (sof tushum + yo'qotilgan)
    CAST(SUM(IIF(status IN (N'Cancelled', N'Returned'), order_total, 0)) * 100.0
         / SUM(IIF(status IN (N'Delivered', N'Cancelled', N'Returned'), order_total, 0)) AS DECIMAL(5,2)) AS yoqotilgan_ulush_foiz
FROM mart.fact_orders;

-- 2. Oylar bo'yicha: buyurtmalar soni va bekor %
SELECT
    FORMAT(order_date, 'yyyy-MM') AS oy,
    COUNT(*) AS buyurtmalar,
    SUM(IIF(status = N'Processing', 1, 0)) AS processing,
    CAST(SUM(IIF(status IN (N'Cancelled', N'Returned'), 1, 0)) * 100.0
         / NULLIF(SUM(IIF(status <> N'Processing', 1, 0)), 0) AS DECIMAL(5,2)) AS bekor_foiz,
    SUM(IIF(status IN (N'Cancelled', N'Returned'), order_total, 0)) AS yoqotilgan_summa
FROM mart.fact_orders
GROUP BY FORMAT(order_date, 'yyyy-MM')
ORDER BY oy;

-- 3. Yo'qotilgan summa: shahar guruhi bo'yicha
SELECT c.city_group AS shahar_guruhi,
       SUM(IIF(o.status = N'Cancelled', o.order_total, 0)) AS bekor_summasi,
       SUM(IIF(o.status = N'Returned',  o.order_total, 0)) AS qaytarish_summasi,
       SUM(IIF(o.status IN (N'Cancelled', N'Returned'), o.order_total, 0)) AS yoqotilgan_summa
FROM mart.fact_orders AS o
JOIN mart.dim_customer AS c ON c.customer_id = o.customer_id
GROUP BY c.city_group
ORDER BY yoqotilgan_summa DESC;

-- 4. Yo'qotilgan summa: to'lov turi bo'yicha, bekor va qaytarish alohida
SELECT payment_method AS tolov_turi,
       SUM(IIF(status = N'Cancelled', 1, 0)) AS bekor_soni,
       SUM(IIF(status = N'Cancelled', order_total, 0)) AS bekor_summasi,
       SUM(IIF(status = N'Returned', 1, 0)) AS qaytarish_soni,
       SUM(IIF(status = N'Returned', order_total, 0)) AS qaytarish_summasi
FROM mart.fact_orders
GROUP BY payment_method
ORDER BY SUM(IIF(status IN (N'Cancelled', N'Returned'), order_total, 0)) DESC;

-- 5. Yo'qotilgan summa: kategoriya bo'yicha (mahsulot qatorlari darajasida)
SELECT p.category AS kategoriya,
       SUM(IIF(f.status = N'Cancelled', f.line_total, 0)) AS bekor_summasi,
       SUM(IIF(f.status = N'Returned',  f.line_total, 0)) AS qaytarish_summasi,
       SUM(IIF(f.status IN (N'Cancelled', N'Returned'), f.line_total, 0)) AS yoqotilgan_summa
FROM mart.fact_order_items AS f
JOIN mart.dim_product AS p ON p.product_id = f.product_id
GROUP BY p.category
ORDER BY yoqotilgan_summa DESC;

-- 6. "Pul qayerda yo'qolyapti": segmentlar jadvali, yo'qotilgan summa bo'yicha tartiblangan
SELECT kesim, segment, yakuniy_buyurtmalar, bekor_foiz, oraliq_past_foiz, oraliq_yuqori_foiz,
       yoqotilgan_summa, holat
FROM mart.v_loss_segments
ORDER BY kesim, yoqotilgan_summa DESC;
GO

-- Nazorat: hamma qiymat PASS bo'lishi kerak
WITH yoqotish AS (
    SELECT SUM(IIF(status IN (N'Cancelled', N'Returned'), line_total, 0)) AS jami
    FROM mart.fact_order_items
),
t AS (
    SELECT N'Platforma bekor % = KPI 3 (22.01)' AS tekshiruv,
           CAST(MAX(platforma_foiz) AS DECIMAL(18,2)) AS natija, CAST(22.01 AS DECIMAL(18,2)) AS kutilgan
    FROM mart.v_loss_segments
    -- Kategoriyadan boshqa 3 ta kesimda har bir buyurtma bitta segmentda: yig'indilar mos kelishi kerak
    UNION ALL SELECT N'To''lov turi: yakuniy buyurtmalar = 1186', SUM(yakuniy_buyurtmalar), 1186
              FROM mart.v_loss_segments WHERE kesim = N'To''lov turi'
    UNION ALL SELECT N'Yetkazish turi: yakuniy buyurtmalar = 1186', SUM(yakuniy_buyurtmalar), 1186
              FROM mart.v_loss_segments WHERE kesim = N'Yetkazish turi'
    UNION ALL SELECT N'Shahar guruhi: yakuniy buyurtmalar = 1186', SUM(yakuniy_buyurtmalar), 1186
              FROM mart.v_loss_segments WHERE kesim = N'Shahar guruhi'
    UNION ALL SELECT N'To''lov turi: bekor buyurtmalar = 261', SUM(bekor_buyurtmalar), 261
              FROM mart.v_loss_segments WHERE kesim = N'To''lov turi'
    UNION ALL SELECT N'To''lov turi: yo''qotilgan summa = jami', SUM(yoqotilgan_summa), (SELECT jami FROM yoqotish)
              FROM mart.v_loss_segments WHERE kesim = N'To''lov turi'
    UNION ALL SELECT N'Kategoriya: yo''qotilgan summa = jami', SUM(yoqotilgan_summa), (SELECT jami FROM yoqotish)
              FROM mart.v_loss_segments WHERE kesim = N'Kategoriya'
    UNION ALL SELECT N'fact_orders va fact_order_items: yo''qotilgan summa teng',
              (SELECT SUM(order_total) FROM mart.fact_orders WHERE status IN (N'Cancelled', N'Returned')),
              (SELECT jami FROM yoqotish)
)
SELECT tekshiruv, natija, kutilgan, CASE WHEN natija = kutilgan THEN 'PASS' ELSE 'FAIL' END AS holat FROM t;
