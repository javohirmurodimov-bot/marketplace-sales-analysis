-- 06_qoshimcha.sql: TZ 4.4 qo'shimcha vazifalari (biz uchun shart).
-- Tushumga oid hammasida KPI 1 ta'rifi: faqat Delivered buyurtmalar, line_total yig'indisi.
USE MarketDB;
GO
CREATE OR ALTER VIEW dbo.delivered_items AS
-- Yetkazilgan buyurtmalarning qatorlari, mahsulot va sotuvchi bilan (4.4 dagi 3 ta vazifa shundan oladi)
SELECT
    o.order_id,
    o.order_date_clean,
    i.product_id,
    p.category,
    p.seller_id,
    i.line_total
FROM dbo.order_items_clean AS i
JOIN dbo.orders_clean      AS o ON o.order_id = i.order_id
JOIN dbo.products_clean    AS p ON p.product_id = i.product_id
WHERE o.status = N'Delivered';
GO

-- 1. Oylar bo'yicha sof tushum (order_date_clean dan oy ajratiladi)
SELECT
    FORMAT(order_date_clean, 'yyyy-MM') AS oy,
    COUNT(DISTINCT order_id)            AS buyurtmalar,
    SUM(line_total)                     AS sof_tushum
FROM dbo.delivered_items
GROUP BY FORMAT(order_date_clean, 'yyyy-MM')
ORDER BY oy;

-- 2. Kategoriyalar bo'yicha sof tushum, kamayish tartibida
SELECT
    category                                                    AS kategoriya,
    SUM(line_total)                                             AS sof_tushum,
    CAST(SUM(line_total) * 100.0 / SUM(SUM(line_total)) OVER () AS DECIMAL(5,2)) AS ulush_foiz
FROM dbo.delivered_items
GROUP BY category
ORDER BY sof_tushum DESC;

-- 3. Eng ko'p tushum keltirgan 5 ta sotuvchi (sellers -> products -> order_items -> orders)
SELECT TOP 5
    s.seller_id,
    s.seller_name,
    s.city,
    COUNT(DISTINCT d.order_id) AS buyurtmalar,
    SUM(d.line_total)          AS sof_tushum
FROM dbo.sellers AS s
JOIN dbo.delivered_items AS d ON d.seller_id = s.seller_id
GROUP BY s.seller_id, s.seller_name, s.city
ORDER BY sof_tushum DESC;

-- 4. Hech qachon buyurtma bermagan mijozlar soni (LEFT JOIN, o'ng tomoni NULL)
SELECT COUNT(*) AS buyurtma_bermaganlar
FROM dbo.customers_clean AS c
LEFT JOIN dbo.orders_clean AS o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL;
GO

-- Nazorat: oylar, kategoriyalar va sotuvchilar yig'indisi KPI 1 ga teng (960 020 900.00),
-- buyurtma bergan + bermagan = 320
WITH kpi1 AS (
    SELECT SUM(i.line_total) AS net_revenue
    FROM dbo.order_items_clean AS i
    JOIN dbo.orders_clean AS o ON o.order_id = i.order_id
    WHERE o.status = N'Delivered'
)
SELECT
    (SELECT net_revenue FROM kpi1)                          AS kpi1,
    (SELECT SUM(t) FROM (SELECT SUM(line_total) t FROM dbo.delivered_items
                         GROUP BY FORMAT(order_date_clean, 'yyyy-MM')) x) AS oylar_yigindisi,
    (SELECT SUM(t) FROM (SELECT SUM(line_total) t FROM dbo.delivered_items
                         GROUP BY category) x)              AS kategoriyalar_yigindisi,
    (SELECT SUM(d.line_total) FROM dbo.sellers s
     JOIN dbo.delivered_items d ON d.seller_id = s.seller_id) AS sotuvchilar_yigindisi,
    (SELECT COUNT(DISTINCT customer_id) FROM dbo.orders_clean) AS buyurtma_berganlar,
    (SELECT COUNT(*) FROM dbo.customers_clean c
     WHERE NOT EXISTS (SELECT 1 FROM dbo.orders_clean o WHERE o.customer_id = c.customer_id)) AS bermaganlar;
