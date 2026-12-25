-- 02_customers.sql: mijozlarni tozalash (C1-C6).
-- Asl dbo.customers o'zgarmaydi, tozalash mantig'i VIEW ichida.
USE MarketDB;
GO
CREATE OR ALTER VIEW dbo.customers_clean AS
WITH takrorsiz AS (
    -- C1: har bir customer_id dan bitta qator (takrorlar aynan bir xil)
    SELECT *, ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY customer_id) AS rn
    FROM dbo.customers
),
tayyor AS (
    SELECT *,
        -- C2: chetki bo'shliqlarni olib tashlash, ketma-ket bo'shliqlarni bittaga tushirish
        REPLACE(REPLACE(REPLACE(TRIM(full_name), ' ', '<>'), '><', ''), '<>', ' ') AS ism,
        -- C3: telefondan bo'shliq, qavs, chiziqcha va + belgisini olib tashlash
        REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(phone, ' ', ''), '(', ''), ')', ''), '-', ''), '+', '') AS raqam
    FROM takrorsiz
    WHERE rn = 1
)
SELECT
    customer_id,
    -- C2: ism va familiyaning birinchi harfi katta (hamma ism 2 so'zdan iborat)
    CAST(
        UPPER(LEFT(ism, 1))
        + LOWER(SUBSTRING(ism, 2, CHARINDEX(' ', ism) - 1))
        + UPPER(SUBSTRING(ism, CHARINDEX(' ', ism) + 1, 1))
        + LOWER(SUBSTRING(ism, CHARINDEX(' ', ism) + 2, 200))
    AS NVARCHAR(200)) AS full_name,
    -- C5: jins bo'sh bo'lsa Noma'lum
    ISNULL(gender, N'Noma''lum') AS gender,
    -- C3: +998XXXXXXXXX, yaroqsiz raqam NULL
    CAST(CASE
        WHEN raqam LIKE '998%' AND LEN(raqam) = 12 THEN '+' + raqam
        WHEN LEN(raqam) = 9 THEN '+998' + raqam
    END AS NVARCHAR(200)) AS phone,
    CAST(CASE
        WHEN raqam IS NULL THEN 'MISSING'
        WHEN (raqam LIKE '998%' AND LEN(raqam) = 12) OR LEN(raqam) = 9 THEN 'OK'
        ELSE 'INVALID'
    END AS NVARCHAR(200)) AS phone_status,
    -- C4: email kichik harfda, bo'shliqsiz; NULL to'ldirilmaydi
    CAST(LOWER(TRIM(email)) AS NVARCHAR(200)) AS email,
    -- C6: 12 ta standart shahar
    CAST(CASE UPPER(TRIM(city))
        WHEN 'TOSHKENT'  THEN N'Toshkent'
        WHEN 'TASHKENT'  THEN N'Toshkent'
        WHEN 'SAMARQAND' THEN N'Samarqand'
        WHEN 'SAMARKAND' THEN N'Samarqand'
        WHEN 'FARG''ONA' THEN N'Farg''ona'
        WHEN 'FARGONA'   THEN N'Farg''ona'
        WHEN 'ANDIJON'   THEN N'Andijon'
        WHEN 'NAMANGAN'  THEN N'Namangan'
        WHEN 'BUXORO'    THEN N'Buxoro'
        WHEN 'QARSHI'    THEN N'Qarshi'
        WHEN 'NUKUS'     THEN N'Nukus'
        WHEN 'URGANCH'   THEN N'Urganch'
        WHEN 'JIZZAX'    THEN N'Jizzax'
        WHEN 'NAVOIY'    THEN N'Navoiy'
        WHEN 'TERMIZ'    THEN N'Termiz'
        ELSE city  -- ro'yxatda yo'q qiymat nazoratda ko'rinib qoladi
    END AS NVARCHAR(200)) AS city,
    registration_date
FROM tayyor;
GO
-- Nazorat: kutilgan 320 qator, 320 xil id
SELECT COUNT(*) AS qatorlar, COUNT(DISTINCT customer_id) AS xil_id FROM dbo.customers_clean;
-- Kutilgan: OK 296, MISSING 13, INVALID 11
SELECT phone_status, COUNT(*) AS soni FROM dbo.customers_clean GROUP BY phone_status ORDER BY soni DESC;
-- Kutilgan: 12 ta shahar
SELECT city, COUNT(*) AS soni FROM dbo.customers_clean GROUP BY city ORDER BY soni DESC;
-- Kutilgan: Ayol, Erkak, Noma'lum
SELECT gender, COUNT(*) AS soni FROM dbo.customers_clean GROUP BY gender ORDER BY soni DESC;
