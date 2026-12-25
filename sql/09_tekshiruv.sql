-- 09_tekshiruv.sql: ma'lumot sifati hisoboti va avtomatik tekshiruv (upgrade TZ, 4 va 5-bo'lim).
--   mart.v_dq_report: har bir band (C1-I3) bo'yicha tozalashdan oldin va keyin nechta xato.
--   mart.v_checks:    barcha tekshiruvlar, har biriga PASS yoki FAIL.
-- Eslatma: SQL Server solishtirishda oxiridagi bo'shliqni e'tiborsiz qoldiradi ('Delivered ' = 'Delivered').
-- Shuning uchun qiymat oxiriga '|' qo'shib, katta-kichik harfni ajratadigan COLLATE bilan solishtiramiz.
USE MarketDB;
GO

CREATE OR ALTER VIEW mart.v_dq_report AS
WITH asl_mijoz AS (
    -- Ilova B: C1-C6 sonlari takrorlar olib tashlangandan keyingi 320 mijoz bo'yicha
    SELECT *, ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY customer_id) AS rn
    FROM dbo.customers
),
m AS (
    SELECT *,
        REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(phone, ' ', ''), '(', ''), ')', ''), '-', ''), '+', '') AS raqam
    FROM asl_mijoz
    WHERE rn = 1
),
hisobot AS (
    SELECT 1 AS tartib, 'C1' AS band, N'Takroriy qatorlar' AS xato,
           (SELECT COUNT(*) - COUNT(DISTINCT customer_id) FROM dbo.customers) AS oldin,
           (SELECT COUNT(*) - COUNT(DISTINCT customer_id) FROM dbo.customers_clean) AS keyin,
           6 AS kutilgan_oldin
    UNION ALL SELECT 2, 'C2', N'Ismda ortiqcha bo''sh joy',
           (SELECT COUNT(*) FROM m WHERE full_name + '|' <> TRIM(full_name) + '|' OR full_name LIKE '%  %'),
           (SELECT COUNT(*) FROM dbo.customers_clean WHERE full_name + '|' <> TRIM(full_name) + '|' OR full_name LIKE '%  %'),
           23
    UNION ALL SELECT 3, 'C2', N'Ism butunlay bosh harfda',
           (SELECT COUNT(*) FROM m WHERE full_name COLLATE Latin1_General_BIN = UPPER(full_name) COLLATE Latin1_General_BIN),
           (SELECT COUNT(*) FROM dbo.customers_clean WHERE full_name COLLATE Latin1_General_BIN = UPPER(full_name) COLLATE Latin1_General_BIN),
           15
    UNION ALL SELECT 4, 'C3', N'Telefon formati boshqacha',
           (SELECT COUNT(*) FROM m WHERE phone NOT LIKE '+998[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]' OR LEN(phone) <> 13),
           (SELECT COUNT(*) FROM dbo.customers_clean WHERE phone NOT LIKE '+998[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]' OR LEN(phone) <> 13),
           87
    UNION ALL SELECT 5, 'C3', N'Yaroqsiz telefon (keyin NULL, INVALID)',
           (SELECT COUNT(*) FROM m WHERE raqam IS NOT NULL AND NOT ((raqam LIKE '998%' AND LEN(raqam) = 12) OR LEN(raqam) = 9)),
           (SELECT COUNT(*) FROM dbo.customers_clean WHERE phone_status = 'INVALID' AND phone IS NOT NULL),
           11
    UNION ALL SELECT 6, 'C3', N'Telefon bo''sh (to''ldirilmaydi, MISSING)',
           (SELECT COUNT(*) FROM m WHERE phone IS NULL),
           (SELECT COUNT(*) FROM dbo.customers_clean WHERE phone_status = 'MISSING'),
           13
    UNION ALL SELECT 7, 'C4', N'Email bosh harf yoki bo''sh joy bilan',
           (SELECT COUNT(*) FROM m WHERE email + '|' COLLATE Latin1_General_BIN <> LOWER(TRIM(email)) + '|' COLLATE Latin1_General_BIN),
           (SELECT COUNT(*) FROM dbo.customers_clean WHERE email + '|' COLLATE Latin1_General_BIN <> LOWER(TRIM(email)) + '|' COLLATE Latin1_General_BIN),
           13
    UNION ALL SELECT 8, 'C4', N'Email bo''sh (to''ldirilmaydi)',
           (SELECT COUNT(*) FROM m WHERE email IS NULL),
           (SELECT COUNT(*) FROM dbo.customers_clean WHERE email IS NULL),
           31
    UNION ALL SELECT 9, 'C5', N'Jins bo''sh',
           (SELECT COUNT(*) FROM m WHERE gender IS NULL),
           (SELECT COUNT(*) FROM dbo.customers_clean WHERE gender IS NULL),
           11
    UNION ALL SELECT 10, 'C6', N'Nostandart shahar yozuvi',
           (SELECT COUNT(*) FROM m WHERE ISNULL(city, '') + '|' COLLATE Latin1_General_BIN NOT IN
               (N'Toshkent|', N'Samarqand|', N'Andijon|', N'Namangan|', N'Farg''ona|', N'Buxoro|',
                N'Qarshi|', N'Nukus|', N'Urganch|', N'Jizzax|', N'Navoiy|', N'Termiz|')),
           (SELECT COUNT(*) FROM dbo.customers_clean WHERE ISNULL(city, '') + '|' COLLATE Latin1_General_BIN NOT IN
               (N'Toshkent|', N'Samarqand|', N'Andijon|', N'Namangan|', N'Farg''ona|', N'Buxoro|',
                N'Qarshi|', N'Nukus|', N'Urganch|', N'Jizzax|', N'Navoiy|', N'Termiz|')),
           30
    UNION ALL SELECT 11, 'P1', N'Nostandart kategoriya',
           (SELECT COUNT(*) FROM dbo.products WHERE ISNULL(category, '') + '|' COLLATE Latin1_General_BIN NOT IN
               (N'Elektronika|', N'Maishiy texnika|', N'Kiyim|', N'Poyabzal|', N'Sport|',
                N'Go''zallik|', N'Bolalar uchun|', N'Uy-ro''zg''or|')),
           (SELECT COUNT(*) FROM dbo.products_clean WHERE ISNULL(category, '') + '|' COLLATE Latin1_General_BIN NOT IN
               (N'Elektronika|', N'Maishiy texnika|', N'Kiyim|', N'Poyabzal|', N'Sport|',
                N'Go''zallik|', N'Bolalar uchun|', N'Uy-ro''zg''or|')),
           6
    UNION ALL SELECT 12, 'P2', N'Brend bo''sh',
           (SELECT COUNT(*) FROM dbo.products WHERE brand IS NULL),
           (SELECT COUNT(*) FROM dbo.products_clean WHERE brand IS NULL),
           5
    UNION ALL SELECT 13, 'P3', N'Mahsulot nomida ortiqcha bo''sh joy',
           (SELECT COUNT(*) FROM dbo.products WHERE product_name + '|' <> TRIM(product_name) + '|'),
           (SELECT COUNT(*) FROM dbo.products_clean WHERE product_name + '|' <> TRIM(product_name) + '|'),
           6
    UNION ALL SELECT 14, 'O1', N'Nostandart status',
           (SELECT COUNT(*) FROM dbo.orders WHERE ISNULL(status, '') + '|' COLLATE Latin1_General_BIN NOT IN
               (N'Delivered|', N'Cancelled|', N'Returned|', N'Processing|')),
           (SELECT COUNT(*) FROM dbo.orders_clean WHERE ISNULL(status, '') + '|' COLLATE Latin1_General_BIN NOT IN
               (N'Delivered|', N'Cancelled|', N'Returned|', N'Processing|')),
           132
    UNION ALL SELECT 15, 'O2', N'Nostandart to''lov turi',
           (SELECT COUNT(*) FROM dbo.orders WHERE payment_method + '|' COLLATE Latin1_General_BIN NOT IN
               (N'Click|', N'Payme|', N'Naqd (kuryerga)|', N'Uzum Nasiya|', N'Bank kartasi|')),
           (SELECT COUNT(*) FROM dbo.orders_clean WHERE payment_method + '|' COLLATE Latin1_General_BIN NOT IN
               (N'Click|', N'Payme|', N'Naqd (kuryerga)|', N'Uzum Nasiya|', N'Bank kartasi|', N'Noma''lum|')),
           46
    UNION ALL SELECT 16, 'O2', N'To''lov turi bo''sh',
           (SELECT COUNT(*) FROM dbo.orders WHERE payment_method IS NULL),
           (SELECT COUNT(*) FROM dbo.orders_clean WHERE payment_method IS NULL),
           17
    UNION ALL SELECT 17, 'O3', N'DD.MM.YYYY formatdagi sana (keyin: o''qilmagan sana)',
           (SELECT COUNT(*) FROM dbo.orders WHERE order_date LIKE '[0-3][0-9].[01][0-9].[12][0-9][0-9][0-9]'),
           (SELECT COUNT(*) FROM dbo.orders_clean WHERE order_date_clean IS NULL),
           20
    UNION ALL SELECT 18, 'I1', N'unit_price bo''sh',
           (SELECT COUNT(*) FROM dbo.order_items WHERE unit_price IS NULL),
           (SELECT COUNT(*) FROM dbo.order_items_clean WHERE unit_price IS NULL),
           62
    UNION ALL SELECT 19, 'I2', N'discount_percent bo''sh',
           (SELECT COUNT(*) FROM dbo.order_items WHERE discount_percent IS NULL),
           (SELECT COUNT(*) FROM dbo.order_items_clean WHERE discount_percent IS NULL),
           88
    UNION ALL SELECT 20, 'I3', N'line_total hisoblanmagan qatorlar',
           (SELECT COUNT(*) FROM dbo.order_items),
           (SELECT COUNT(*) FROM dbo.order_items_clean WHERE line_total IS NULL),
           2041
)
SELECT
    tartib,
    band,
    xato,
    oldin,
    keyin,
    kutilgan_oldin,
    -- Bo'sh telefon va email to'ldirilmaydi (TZ), ular keyin ham o'sha sonda qoladi
    CAST(CASE WHEN tartib IN (6, 8) THEN N'Belgilandi, to''ldirilmaydi'
              WHEN keyin = 0       THEN N'Tuzatildi'
              ELSE N'Qoldi' END AS NVARCHAR(200)) AS natija
FROM hisobot;
GO

CREATE OR ALTER VIEW mart.v_checks AS
WITH kpi1 AS (
    SELECT SUM(i.line_total) AS net_revenue
    FROM dbo.order_items_clean AS i
    JOIN dbo.orders_clean AS o ON o.order_id = i.order_id
    WHERE o.status = N'Delivered'
),
yetkazilgan AS (
    -- mart dagi yetkazilgan qatorlar, mijoz va mahsulot bilan (yig'indilar uchun)
    SELECT f.order_date, f.seller_id, f.line_total, p.category, c.city_group
    FROM mart.fact_order_items AS f
    JOIN mart.dim_product  AS p ON p.product_id = f.product_id
    JOIN mart.dim_customer AS c ON c.customer_id = f.customer_id
    WHERE f.status = N'Delivered'
),
t AS (
    -- 1. Ustoz TZ si (1-hujjat, 9-bo'lim)
    SELECT 1 AS tartib, N'Ustoz TZ' AS guruh, N'dbo.customers qatorlari' AS tekshiruv,
           CAST((SELECT COUNT(*) FROM dbo.customers) AS DECIMAL(18,2)) AS natija, CAST(326 AS DECIMAL(18,2)) AS kutilgan
    UNION ALL SELECT 2,  N'Ustoz TZ', N'dbo.sellers qatorlari',     (SELECT COUNT(*) FROM dbo.sellers), 12
    UNION ALL SELECT 3,  N'Ustoz TZ', N'dbo.products qatorlari',    (SELECT COUNT(*) FROM dbo.products), 65
    UNION ALL SELECT 4,  N'Ustoz TZ', N'dbo.orders qatorlari',      (SELECT COUNT(*) FROM dbo.orders), 1200
    UNION ALL SELECT 5,  N'Ustoz TZ', N'dbo.order_items qatorlari', (SELECT COUNT(*) FROM dbo.order_items), 2041
    UNION ALL SELECT 6,  N'Ustoz TZ', N'customers_clean qatorlari', (SELECT COUNT(*) FROM dbo.customers_clean), 320
    UNION ALL SELECT 7,  N'Ustoz TZ', N'customers_clean takroriy customer_id',
              (SELECT COUNT(*) - COUNT(DISTINCT customer_id) FROM dbo.customers_clean), 0
    UNION ALL SELECT 8,  N'Ustoz TZ', N'orders_clean.status turli qiymatlari', (SELECT COUNT(DISTINCT status) FROM dbo.orders_clean), 4
    UNION ALL SELECT 9,  N'Ustoz TZ', N'order_items_clean qatorlari', (SELECT COUNT(*) FROM dbo.order_items_clean), 2041
    UNION ALL SELECT 10, N'Ustoz TZ', N'order_items_clean: unit_price yoki discount_percent NULL',
              (SELECT COUNT(*) FROM dbo.order_items_clean WHERE unit_price IS NULL OR discount_percent IS NULL), 0
    UNION ALL SELECT 11, N'Ustoz TZ', N'orders_clean.order_date_clean NULL',
              (SELECT COUNT(*) FROM dbo.orders_clean WHERE order_date_clean IS NULL), 0
    UNION ALL SELECT 12, N'Ustoz TZ', N'products_clean.category turli qiymatlari', (SELECT COUNT(DISTINCT category) FROM dbo.products_clean), 8
    UNION ALL SELECT 13, N'Ustoz TZ', N'Buyurtma bergan + bermagan mijozlar',
              (SELECT COUNT(DISTINCT customer_id) FROM dbo.orders_clean)
              + (SELECT COUNT(*) FROM dbo.customers_clean AS c
                 WHERE NOT EXISTS (SELECT 1 FROM dbo.orders_clean AS o WHERE o.customer_id = c.customer_id)), 320
    -- 2. Ma'lumot sifati: "oldin" sonlari Ilova B ga mos, tuzatiladigan xato qolmagan
    UNION ALL SELECT 20, N'Ma''lumot sifati', N'Ilova B dan farq qilgan bandlar',
              (SELECT COUNT(*) FROM mart.v_dq_report WHERE oldin <> kutilgan_oldin), 0
    UNION ALL SELECT 21, N'Ma''lumot sifati', N'Tozalashdan keyin qolgan xatolar',
              (SELECT COUNT(*) FROM mart.v_dq_report WHERE natija = N'Qoldi'), 0
    -- 3. mart qatorlari soni
    UNION ALL SELECT 30, N'mart', N'mart.fact_order_items qatorlari', (SELECT COUNT(*) FROM mart.fact_order_items), 2041
    UNION ALL SELECT 31, N'mart', N'mart.fact_orders qatorlari',      (SELECT COUNT(*) FROM mart.fact_orders), 1200
    UNION ALL SELECT 32, N'mart', N'mart.dim_customer qatorlari',     (SELECT COUNT(*) FROM mart.dim_customer), 320
    -- 4. Yaxlitlik: yetim qatorlar va takroriy ID lar
    UNION ALL SELECT 40, N'Yaxlitlik', N'fact_order_items: dim_customer da yo''q customer_id',
              (SELECT COUNT(*) FROM mart.fact_order_items AS f
               WHERE NOT EXISTS (SELECT 1 FROM mart.dim_customer AS d WHERE d.customer_id = f.customer_id)), 0
    UNION ALL SELECT 41, N'Yaxlitlik', N'fact_order_items: dim_product da yo''q product_id',
              (SELECT COUNT(*) FROM mart.fact_order_items AS f
               WHERE NOT EXISTS (SELECT 1 FROM mart.dim_product AS d WHERE d.product_id = f.product_id)), 0
    UNION ALL SELECT 42, N'Yaxlitlik', N'fact_order_items: dim_seller da yo''q seller_id',
              (SELECT COUNT(*) FROM mart.fact_order_items AS f
               WHERE NOT EXISTS (SELECT 1 FROM mart.dim_seller AS d WHERE d.seller_id = f.seller_id)), 0
    UNION ALL SELECT 43, N'Yaxlitlik', N'fact_orders: dim_customer da yo''q customer_id',
              (SELECT COUNT(*) FROM mart.fact_orders AS f
               WHERE NOT EXISTS (SELECT 1 FROM mart.dim_customer AS d WHERE d.customer_id = f.customer_id)), 0
    UNION ALL SELECT 44, N'Yaxlitlik', N'dim_customer takroriy ID',
              (SELECT COUNT(*) - COUNT(DISTINCT customer_id) FROM mart.dim_customer), 0
    UNION ALL SELECT 45, N'Yaxlitlik', N'dim_product takroriy ID',
              (SELECT COUNT(*) - COUNT(DISTINCT product_id) FROM mart.dim_product), 0
    UNION ALL SELECT 46, N'Yaxlitlik', N'dim_seller takroriy ID',
              (SELECT COUNT(*) - COUNT(DISTINCT seller_id) FROM mart.dim_seller), 0
    -- 5. Yig'indilar KPI 1 ga teng
    UNION ALL SELECT 50, N'Yig''indilar', N'Oylar bo''yicha tushum yig''indisi = KPI 1',
              (SELECT SUM(s) FROM (SELECT SUM(line_total) AS s FROM yetkazilgan
                                   GROUP BY YEAR(order_date), MONTH(order_date)) AS x),
              (SELECT net_revenue FROM kpi1)
    UNION ALL SELECT 51, N'Yig''indilar', N'Kategoriyalar bo''yicha tushum yig''indisi = KPI 1',
              (SELECT SUM(s) FROM (SELECT SUM(line_total) AS s FROM yetkazilgan GROUP BY category) AS x),
              (SELECT net_revenue FROM kpi1)
    UNION ALL SELECT 52, N'Yig''indilar', N'Sotuvchilar bo''yicha tushum yig''indisi = KPI 1',
              (SELECT SUM(s) FROM (SELECT SUM(line_total) AS s FROM yetkazilgan GROUP BY seller_id) AS x),
              (SELECT net_revenue FROM kpi1)
    UNION ALL SELECT 53, N'Yig''indilar', N'Shahar guruhlari bo''yicha tushum yig''indisi = KPI 1',
              (SELECT SUM(s) FROM (SELECT SUM(line_total) AS s FROM yetkazilgan GROUP BY city_group) AS x),
              (SELECT net_revenue FROM kpi1)
    UNION ALL SELECT 54, N'Yig''indilar', N'fact_orders dagi tushum = KPI 1',
              (SELECT SUM(order_total) FROM mart.fact_orders WHERE status = N'Delivered'),
              (SELECT net_revenue FROM kpi1)
)
SELECT
    tartib,
    guruh,
    tekshiruv,
    natija,
    kutilgan,
    CAST(CASE WHEN natija = kutilgan THEN 'PASS' ELSE 'FAIL' END AS NVARCHAR(200)) AS holat
FROM t;
GO

-- Natija: ma'lumot sifati hisoboti va tekshiruvlar
SELECT band, xato, oldin, keyin, kutilgan_oldin, natija FROM mart.v_dq_report ORDER BY tartib;
SELECT guruh, tekshiruv, natija, kutilgan, holat FROM mart.v_checks ORDER BY tartib;
-- Kutilgan: FAIL = 0
SELECT holat, COUNT(*) AS soni FROM mart.v_checks GROUP BY holat;
