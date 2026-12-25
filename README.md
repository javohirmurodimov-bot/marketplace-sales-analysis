# Marketplace savdo tahlili: SQL + Power BI

Onlayn marketplace ma'lumotini SQL Server da tozalash, 3 ta asosiy KPI ni hisoblash va Power BI da tahlil qilish.
Asosiy savol: **biznesda nima bo'lyapti, pul qayerda yo'qolyapti va nima qilish kerak.**

Muallif: Murodimov Javoxir · 2026-yil dekabr · yakka loyiha

## Natija qisqacha

| Ko'rsatkich | Qiymat |
|---|---|
| Sof tushum, KPI 1 (faqat yetkazilgan) | 960 020 900 so'm |
| O'rtacha chek, KPI 2 (AOV) | 1 037 860 so'm |
| Bekor va qaytarish darajasi, KPI 3 | 22,01% |
| Mediana chek | 420 000 so'm |
| Bekor va qaytarishda yo'qolgan summa | 235 703 550 so'm (mumkin bo'lgan tushumning 19,7%) |

Topilmalar:

1. **Yo'qotish platformaga xos.** 4 ta kesimdagi 24 segmentdan birortasi platforma o'rtachasidan ajralib turmaydi (23 tasi tasodifiy oraliqda, 1 tasida ma'lumot kam).
2. **Pul ko'p yo'qolayotgan joy:** maishiy texnika tushumning 21,4% ini beradi, lekin yo'qotishning 33,5% i unga to'g'ri keladi; Toshkent yo'qotishning 47,1% i (yakuniy buyurtmalarning 49,2% i shu yerda).
3. **Sabab noma'lum:** ma'lumotda bekor qilish sababi va yetkazilgan sana yo'q.

Tavsiyalar va har bir topilmaning to'liq tahlili: [`docs/3_MarketDB_Xulosa.docx`](docs/3_MarketDB_Xulosa.docx).

## Ma'lumot

5 ta CSV, 2026-yil yanvar–oktyabr: `customers` (326), `sellers` (12), `products` (65), `orders` (1 200), `order_items` (2 041).
Ichida takrorlar, NULL lar, turlicha yozilgan qiymatlar va ikki xil sana formati bor.

**CSV fayllar repoga qo'shilmaydi** (`.gitignore`). Tayyor hisobot data bilan birga [`powerbi/MarketDB.pbix`](powerbi/MarketDB.pbix) faylida: yuklab olib, Power BI Desktop da oching.

## Arxitektura

```
CSV  ->  dbo.customers, ...          asl jadvallar (o'zgartirilmaydi)
     ->  dbo.*_clean                 tozalash VIEW lari (ustoz TZ si, 15 band)
     ->  mart.*                      tahlil VIEW lari (upgrade)
     ->  Power BI                    faqat mart ni o'qiydi, Power Query da tozalash yo'q
```

Hamma tozalash SQL da. `mart` jadval nusxasi emas, VIEW: tozalash qoidasi o'zgarsa, hamma narsa o'zi yangilanadi.

## Tuzilma

| Papka / fayl | Tarkibi |
|---|---|
| `sql/01–07` | Ustoz TZ si: import, tozalash (C1–C6, P1–P3, O1–O3, I1–I3), KPI, qo'shimcha vazifalar, nazorat |
| `sql/08–14` | Upgrade: `mart` qatlami, avtomatik tekshiruv (`mart.v_checks`, `mart.v_dq_report`), mijozlar (RFM), mahsulot (ABC), bekor va qaytarish, umumiy ko'rsatkichlar, `mart.v_kpi` |
| `topshirish/` | Ustozga topshiriladigan yagona SQL fayl va KPI skrinshoti |
| `powerbi/` | Power BI loyihasi (`.pbip`): 6 sahifa, 67 ta DAX o'lchov |
| `powerbi/tools/` | Model (TMDL) va sahifalarni (PBIR) yaratgan Python skriptlar |
| `docs/` | 2-hujjat (upgrade rejasi), xulosa va taqdimot |
| `docs/tools/` | Xulosa (`.docx`) va taqdimotni (`.pptx`) yaratgan skriptlar |

Power BI sahifalari: 1. Umumiy · 2. Mijozlar · 3. Mahsulot va sotuvchi · 4. Bekor va qaytarish · 5. Pul qayerda yo'qolyapti · 6. Ma'lumot sifati.

## Qanday ishga tushiriladi

Kerak: SQL Server 2017 yoki yangisi (`TRIM` uchun), SSMS, Power BI Desktop.

1. 5 ta CSV ni `C:\Users\Public\marketdb_data\` papkasiga ko'chiring (boshqa joy bo'lsa, `sql/01_import.sql` dagi yo'llarni o'zgartiring).
2. SSMS da `sql/` dagi fayllarni tartib bilan ishga tushiring: `01` dan `14` gacha. Har bir faylning oxirida nazorat so'rovi bor.
   Faqat ustoz TZ si kerak bo'lsa: `topshirish/Murodimov_Javoxir_MarketDB.sql` (01–07 bitta faylda).
3. Tekshiring: `SELECT holat, COUNT(*) FROM mart.v_checks GROUP BY holat;` natijasi `PASS 30` bo'lishi kerak.
4. `powerbi/MarketDB.pbip` ni oching. Boshqa serverda bo'lsa: **Transform data → Edit parameters** da `Server` va `Database` ni o'zgartiring. Keyin **Refresh**.

## Raqamlar qanday tekshirilgan

- `01–14` fayllar bo'sh bazada noldan ishga tushiriladi: 76 ta nazoratning hammasi PASS.
- Tozalashdan oldingi xatolar soni topshiriqdagi ro'yxat bilan aynan bir xil, tozalashdan keyin xato qolmaydi.
- Oy, kategoriya, sotuvchi va shahar bo'yicha tushum yig'indisi KPI 1 ga teng.
- Uchala KPI SQL va Power BI (DAX) da bir xil: 6-sahifadagi "SQL = DAX" jadvali, 3/3 PASS.

## Qoidalar va cheklovlar

- Faqat SQL va Power BI (DAX). Power BI da AI vizuallar, xarita va avtomatik yoziladigan xulosa ishlatilmagan: hamma hisob qo'lda yozilgan va tushuntiriladi.
- Tannarx va komissiya yo'q, shuning uchun foyda emas, tushum hisoblangan.
- Bekor qilish sababi va yetkazilgan sana yo'q: sabablar faqat gipoteza.
- Ma'lumot 10 oylik va kichik: prognoz va statistik test qilinmagan; segmentlar farqi "tasodifiy oraliq" bilan tekshirilgan.
- Import `BULK INSERT` bilan: SSMS ning Import Flat File ustasi matn boshidagi bo'sh joylarni jimgina o'chirib, asl ma'lumotni o'zgartiradi (sababi `sql/01_import.sql` da yozilgan).
