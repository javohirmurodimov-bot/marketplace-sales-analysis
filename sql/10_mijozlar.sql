-- 10_mijozlar.sql: mijozlar tahlili (upgrade TZ, 6.2-bo'lim; Power BI 2-sahifa).
-- Qarorlar (tasdiqlangan, 2026-12-10):
--   "Xarid qilgan" va xarid chastotasi = istalgan statusdagi buyurtma (260 mijoz, 1-hujjatdagi 260 + 60 = 320).
--   RFM faqat yetkazilgan buyurtmalar bo'yicha, hisob sanasi 2026-10-31.
--   Buyurtmasi bor, lekin birortasi yetkazilmagan mijozlar alohida guruh: "Yetkazilgan xaridi yo'q".
USE MarketDB;
GO

CREATE OR ALTER VIEW mart.v_customer_rfm AS
WITH buyurtmalar AS (
    -- Har bir mijoz bo'yicha: barcha buyurtmalar va yetkazilganlar
    SELECT
        customer_id,
        COUNT(*)                                             AS orders_count,
        SUM(IIF(status = N'Delivered', 1, 0))                AS delivered_orders,
        SUM(IIF(status = N'Delivered', order_total, 0))      AS net_revenue,
        MAX(IIF(status = N'Delivered', order_date, NULL))    AS last_delivered_date
    FROM mart.fact_orders
    GROUP BY customer_id
),
qiymatlar AS (
    SELECT
        c.customer_id,
        c.city_group,
        c.registration_year,
        ISNULL(b.orders_count, 0)     AS orders_count,
        ISNULL(b.delivered_orders, 0) AS delivered_orders,
        ISNULL(b.net_revenue, 0)      AS net_revenue,
        b.last_delivered_date,
        -- R: oxirgi yetkazilgan xariddan hisob sanasigacha kunlar
        DATEDIFF(DAY, b.last_delivered_date, '2026-10-31') AS recency_days
    FROM mart.dim_customer AS c
    LEFT JOIN buyurtmalar  AS b ON b.customer_id = c.customer_id
),
ballar AS (
    SELECT *,
        -- R ball: qancha yaqinda xarid qilgan bo'lsa, ball shuncha yuqori
        CASE WHEN delivered_orders = 0 THEN NULL
             WHEN recency_days <= 20  THEN 5
             WHEN recency_days <= 45  THEN 4
             WHEN recency_days <= 90  THEN 3
             WHEN recency_days <= 150 THEN 2
             ELSE 1 END AS r_score,
        -- F ball: TZ dagi qat'iy chegaralar (1, 2, 3-4, 5-9, 10+)
        CASE WHEN delivered_orders = 0 THEN NULL
             WHEN delivered_orders = 1 THEN 1
             WHEN delivered_orders = 2 THEN 2
             WHEN delivered_orders <= 4 THEN 3
             WHEN delivered_orders <= 9 THEN 4
             ELSE 5 END AS f_score,
        -- M ball: sof tushum, so'mda
        CASE WHEN delivered_orders = 0 THEN NULL
             WHEN net_revenue < 400000  THEN 1
             WHEN net_revenue < 1300000 THEN 2
             WHEN net_revenue < 2500000 THEN 3
             WHEN net_revenue < 5000000 THEN 4
             ELSE 5 END AS m_score
    FROM qiymatlar
)
, segmentli AS (
SELECT
    customer_id,
    city_group,
    registration_year,
    orders_count,
    -- Xarid chastotasi guruhi (barcha buyurtmalar bo'yicha)
    CAST(CASE WHEN orders_count = 0   THEN N'0'
              WHEN orders_count = 1   THEN N'1'
              WHEN orders_count = 2   THEN N'2'
              WHEN orders_count <= 4  THEN N'3-4'
              WHEN orders_count <= 9  THEN N'5-9'
              WHEN orders_count <= 14 THEN N'10-14'
              ELSE N'15+' END AS NVARCHAR(200)) AS frequency_band,
    delivered_orders,
    net_revenue,
    last_delivered_date,
    recency_days,
    r_score,
    f_score,
    m_score,
    -- Segment: qoidalar TZ dagi tartibda tekshiriladi, birinchi mos kelgani olinadi
    CAST(CASE
        WHEN orders_count = 0      THEN N'Buyurtma bermagan'
        WHEN delivered_orders = 0  THEN N'Yetkazilgan xaridi yo''q'
        WHEN r_score >= 4 AND f_score >= 4 THEN N'Chempionlar'
        WHEN f_score >= 4                  THEN N'Sodiq'
        WHEN r_score >= 4 AND f_score <= 3 THEN N'Istiqbolli'
        WHEN r_score <= 2 AND f_score >= 3 THEN N'Xavf ostida'
        WHEN r_score <= 2 AND f_score <= 2 THEN N'Uxlab qolgan'
        ELSE N'O''rtacha'
    END AS NVARCHAR(200)) AS segment
FROM ballar
)
SELECT
    *,
    -- Power BI da grafiklarni to'g'ri tartibda chiqarish uchun (faqat tartib raqami)
    CASE frequency_band WHEN N'0' THEN 0 WHEN N'1' THEN 1 WHEN N'2' THEN 2 WHEN N'3-4' THEN 3
                        WHEN N'5-9' THEN 4 WHEN N'10-14' THEN 5 ELSE 6 END AS frequency_order,
    CASE segment WHEN N'Chempionlar' THEN 1 WHEN N'Sodiq' THEN 2 WHEN N'Istiqbolli' THEN 3
                 WHEN N'O''rtacha' THEN 4 WHEN N'Xavf ostida' THEN 5 WHEN N'Uxlab qolgan' THEN 6
                 WHEN N'Yetkazilgan xaridi yo''q' THEN 7 ELSE 8 END AS segment_order
FROM segmentli;
GO

-- 1. Umumiy: mijozlar, xarid qilganlar, buyurtma bermaganlar, qayta xarid ulushi
SELECT
    COUNT(*)                                AS mijozlar,
    SUM(IIF(orders_count > 0, 1, 0))        AS xarid_qilganlar,
    SUM(IIF(orders_count = 0, 1, 0))        AS buyurtma_bermaganlar,
    SUM(IIF(orders_count >= 2, 1, 0))       AS qayta_xarid_qilganlar,
    -- Qayta xarid % = 2+ buyurtma berganlar / xarid qilganlar
    CAST(SUM(IIF(orders_count >= 2, 1, 0)) * 100.0 / SUM(IIF(orders_count > 0, 1, 0)) AS DECIMAL(5,2)) AS qayta_xarid_foiz
FROM mart.v_customer_rfm;

-- 2. Buyurtma bermaganlar, ro'yxatdan o'tgan yili bo'yicha
SELECT
    registration_year                 AS royxat_yili,
    COUNT(*)                          AS mijozlar,
    SUM(IIF(orders_count = 0, 1, 0))  AS buyurtma_bermaganlar
FROM mart.v_customer_rfm
GROUP BY registration_year
ORDER BY registration_year;

-- 3. Xarid chastotasi: necha mijoz necha marta buyurtma bergan
SELECT frequency_band AS buyurtmalar_soni, COUNT(*) AS mijozlar
FROM mart.v_customer_rfm
WHERE orders_count > 0
GROUP BY frequency_band
ORDER BY MIN(orders_count);

-- 4. Tushum konsentratsiyasi: tushum bo'yicha top 20% mijozlar umumiy tushumning necha foizi
WITH tartiblangan AS (
    SELECT net_revenue,
           ROW_NUMBER() OVER (ORDER BY net_revenue DESC) AS orin,
           COUNT(*) OVER () AS jami
    FROM mart.v_customer_rfm
    WHERE delivered_orders > 0   -- tushum keltirgan mijozlar
)
SELECT
    MAX(jami)                                          AS tushum_keltirganlar,
    SUM(IIF(orin <= CEILING(jami * 0.2), 1, 0))        AS top_20_foiz_mijozlar,
    SUM(IIF(orin <= CEILING(jami * 0.2), net_revenue, 0)) AS top_20_tushum,
    CAST(SUM(IIF(orin <= CEILING(jami * 0.2), net_revenue, 0)) * 100.0 / SUM(net_revenue) AS DECIMAL(5,2)) AS top_20_ulush_foiz
FROM tartiblangan;

-- 5. Shahar guruhlari bo'yicha sof tushum
SELECT city_group AS shahar_guruhi, COUNT(*) AS mijozlar,
       SUM(IIF(orders_count > 0, 1, 0)) AS xarid_qilganlar, SUM(net_revenue) AS sof_tushum
FROM mart.v_customer_rfm
GROUP BY city_group
ORDER BY sof_tushum DESC;

-- 6. RFM segmentlar
SELECT segment, COUNT(*) AS mijozlar, SUM(net_revenue) AS sof_tushum,
       CAST(SUM(net_revenue) * 100.0 / SUM(SUM(net_revenue)) OVER () AS DECIMAL(5,2)) AS tushum_ulushi_foiz
FROM mart.v_customer_rfm
GROUP BY segment
ORDER BY sof_tushum DESC;
GO

-- Nazorat: hamma qiymat PASS bo'lishi kerak
WITH kpi1 AS (
    SELECT SUM(line_total) AS net_revenue FROM mart.fact_order_items WHERE status = N'Delivered'
),
t AS (
    SELECT N'v_customer_rfm qatorlari = 320' AS tekshiruv,
           CAST(COUNT(*) AS DECIMAL(18,2)) AS natija, CAST(320 AS DECIMAL(18,2)) AS kutilgan FROM mart.v_customer_rfm
    UNION ALL SELECT N'Xarid qilganlar = 260', SUM(IIF(orders_count > 0, 1, 0)), 260 FROM mart.v_customer_rfm
    UNION ALL SELECT N'Buyurtma bermaganlar = 60', SUM(IIF(orders_count = 0, 1, 0)), 60 FROM mart.v_customer_rfm
    UNION ALL SELECT N'Barcha buyurtmalar = 1200', SUM(orders_count), 1200 FROM mart.v_customer_rfm
    UNION ALL SELECT N'Yetkazilgan buyurtmalar = 925', SUM(delivered_orders), 925 FROM mart.v_customer_rfm
    UNION ALL SELECT N'RFM ballari bor mijozlar = 244', SUM(IIF(r_score IS NOT NULL AND f_score IS NOT NULL AND m_score IS NOT NULL, 1, 0)), 244 FROM mart.v_customer_rfm
    UNION ALL SELECT N'Mijozlar tushumi yig''indisi = KPI 1', SUM(net_revenue), (SELECT net_revenue FROM kpi1) FROM mart.v_customer_rfm
)
SELECT tekshiruv, natija, kutilgan, CASE WHEN natija = kutilgan THEN 'PASS' ELSE 'FAIL' END AS holat FROM t;
