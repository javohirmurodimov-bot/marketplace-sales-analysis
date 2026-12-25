"""MarketDB semantic model (TMDL) generatori.

Power BI faqat mart VIEW larini o'qiydi (upgrade TZ, 3-qoida): Power Query da tozalash yo'q.
Ishlatish: python build_model.py   (MarketDB.SemanticModel/definition papkasini qayta yozadi)
"""
import os, shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEF = os.path.join(ROOT, "MarketDB.SemanticModel", "definition")
T = "\t"

# mart VIEW lari: (jadval, [(ustun, tur)])  tur: int, dec, str, date
SQL_TABLES = {
    "fact_order_items": [("order_item_id", "int"), ("order_id", "int"), ("order_date", "date"), ("customer_id", "int"),
                         ("product_id", "int"), ("seller_id", "int"), ("status", "str"), ("payment_method", "str"),
                         ("delivery_type", "str"), ("quantity", "int"), ("unit_price", "dec"), ("discount_percent", "dec"),
                         ("gross_amount", "dec"), ("discount_amount", "dec"), ("line_total", "dec")],
    "fact_orders": [("order_id", "int"), ("order_date", "date"), ("customer_id", "int"), ("status", "str"),
                    ("payment_method", "str"), ("delivery_type", "str"), ("items_count", "int"), ("sellers_count", "int"),
                    ("order_total", "dec")],
    "dim_customer": [("customer_id", "int"), ("full_name", "str"), ("gender", "str"), ("city", "str"), ("city_group", "str"),
                     ("registration_date", "date"), ("registration_year", "int")],
    "dim_product": [("product_id", "int"), ("product_name", "str"), ("category", "str"), ("brand", "str"), ("price", "dec"),
                    ("seller_id", "int")],
    "dim_seller": [("seller_id", "int"), ("seller_name", "str"), ("city", "str"), ("rating", "dec"), ("rating_status", "str"),
                   ("joined_date", "date")],
    "v_customer_rfm": [("customer_id", "int"), ("city_group", "str"), ("registration_year", "int"), ("orders_count", "int"),
                       ("frequency_band", "str"), ("delivered_orders", "int"), ("net_revenue", "dec"),
                       ("last_delivered_date", "date"), ("recency_days", "int"), ("r_score", "int"), ("f_score", "int"),
                       ("m_score", "int"), ("segment", "str"), ("frequency_order", "int"), ("segment_order", "int")],
    "v_product_abc": [("product_id", "int"), ("product_name", "str"), ("category", "str"), ("brand", "str"),
                      ("net_revenue", "dec"), ("units_sold", "int"), ("revenue_rank", "int"), ("cumulative_share", "dec"),
                      ("abc_class", "str")],
    "v_seller_summary": [("seller_id", "int"), ("seller_name", "str"), ("city", "str"), ("category", "str"), ("rating", "dec"),
                         ("rating_status", "str"), ("rating_text", "str"), ("net_revenue", "dec"), ("delivered_orders", "int"),
                         ("aov", "dec")],
    "v_order_value_band": [("order_id", "int"), ("order_date", "date"), ("order_total", "dec"), ("value_band", "str"),
                           ("band_order", "int")],
    "v_checks": [("tartib", "int"), ("guruh", "str"), ("tekshiruv", "str"), ("natija", "dec"), ("kutilgan", "dec"), ("holat", "str")],
    "v_dq_report": [("tartib", "int"), ("band", "str"), ("xato", "str"), ("oldin", "int"), ("keyin", "int"),
                    ("kutilgan_oldin", "int"), ("natija", "str")],
    "v_kpi": [("tartib", "int"), ("kpi_nomi", "str"), ("qiymat", "dec")],
}
# Kalit ustunlar (yashirin emas, lekin yig'ilmaydi) va saralash
SORT_BY = {("v_order_value_band", "value_band"): "band_order",
           # Jadvallarda SQL dagi tartib saqlanishi uchun (har bir qiymat bitta qatorga mos)
           ("v_checks", "tekshiruv"): "tartib", ("v_dq_report", "xato"): "tartib", ("v_kpi", "kpi_nomi"): "tartib"}
# Formatni alohida berish kerak bo'lgan ustunlar
FMT = {("fact_order_items", "discount_percent"): "0", ("v_checks", "natija"): "#,0.##", ("v_checks", "kutilgan"): "#,0.##",
       ("v_kpi", "qiymat"): "#,0.##", ("v_product_abc", "cumulative_share"): "0.00"}
MONEY = {"unit_price", "gross_amount", "discount_amount", "line_total", "order_total", "price", "net_revenue", "aov"}

TYPES = {"int": "int64", "dec": "decimal", "str": "string", "date": "dateTime"}


def q(name):
    # Bo'sh joy yoki belgi bo'lsa qo'shtirnoq ichida; nom ichidagi apostrof ikkilantiriladi
    return "'" + name.replace("'", "''") + "'" if any(c in name for c in " '.-%/()=") else name


def column(name, kind, table, extra=()):
    out = [f"{T}column {q(name)}", f"{T*2}dataType: {TYPES[kind]}"]
    if (table, name) in FMT:
        out.append(f"{T*2}formatString: {FMT[(table, name)]}")
    elif kind == "date":
        out.append(f"{T*2}formatString: yyyy-mm-dd")
    elif kind == "dec":
        out.append(f"{T*2}formatString: {'#,0' if name in MONEY else '#,0.00'}")
    elif kind == "int":
        out.append(f"{T*2}formatString: 0")
    out.append(f"{T*2}summarizeBy: none")
    out.append(f"{T*2}sourceColumn: {name}")
    if name in ("frequency_order", "segment_order", "band_order", "tartib"):
        out.append(f"{T*2}isHidden")  # faqat saralash uchun
    if (table, name) in SORT_BY:
        out.append(f"{T*2}sortByColumn: {SORT_BY[(table, name)]}")
    out += list(extra)
    return "\n".join(out)


def sql_table(name, cols, calc_cols=""):
    m = [
        "let",
        "    Manba = Sql.Database(Server, Database),",
        f'    Jadval = Manba{{[Schema = "mart", Item = "{name}"]}}[Data]',
        "in",
        "    Jadval",
    ]
    parts = [f"table {name}", ""]
    parts += [column(c, k, name) + "\n" for c, k in cols]
    if calc_cols:
        parts.append(calc_cols)
    parts.append(f"{T}partition {name} = m")
    parts.append(f"{T*2}mode: import")
    parts.append(f"{T*2}source =")
    parts += [T * 4 + line for line in m]
    parts.append("")
    return "\n".join(parts) + "\n"


def calc_column(name, expr, kind, extra=()):
    out = [f"{T}column {q(name)} = {expr}", f"{T*2}dataType: {TYPES[kind]}", f"{T*2}summarizeBy: none"]
    out += list(extra)
    return "\n".join(out) + "\n"


# Saralash raqamlari SQL view da (Power BI ustunni o'zidan hisoblangan ustun bo'yicha saralay olmaydi)
RFM_CALC = ""
SORT_BY[("v_customer_rfm", "frequency_band")] = "frequency_order"
SORT_BY[("v_customer_rfm", "segment")] = "segment_order"

# ---------------------------------------------------------------- o'lchovlar
# (nom, ifoda, format, papka). Ta'riflar 1-hujjat 7-bo'lim va 2-hujjat 6-7-bo'limlardan.
D = 'fact_order_items[status] = "Delivered"'
MEASURES = [
    # 1. KPI (1-hujjat, 7-bo'lim)
    ("Net Revenue", f"CALCULATE ( SUM ( fact_order_items[line_total] ), {D} )", "#,0", "1. KPI"),
    ("Yetkazilgan buyurtmalar", f"CALCULATE ( DISTINCTCOUNT ( fact_order_items[order_id] ), {D} )", "#,0", "1. KPI"),
    ("AOV", "ROUND ( DIVIDE ( [Net Revenue], [Yetkazilgan buyurtmalar] ), 0 )", "#,0", "1. KPI"),
    ("Yakuniy buyurtmalar", 'CALCULATE ( DISTINCTCOUNT ( fact_order_items[order_id] ), fact_order_items[status] <> "Processing" )', "#,0", "1. KPI"),
    ("Bekor buyurtmalar", 'CALCULATE ( DISTINCTCOUNT ( fact_order_items[order_id] ), fact_order_items[status] IN { "Cancelled", "Returned" } )', "#,0", "1. KPI"),
    ("Bekor %", "DIVIDE ( [Bekor buyurtmalar], [Yakuniy buyurtmalar] )", "0.0%", "1. KPI"),
    ("KPI 3 (%)", "ROUND ( [Bekor %] * 100, 2 )", "0.00", "1. KPI"),
    # 2. Umumiy (6.1)
    ("Mediana chek", 'MEDIANX ( FILTER ( fact_orders, fact_orders[status] = "Delivered" ), fact_orders[order_total] )', "#,0", "2. Umumiy"),
    ("Buyurtmalar", "COUNTROWS ( fact_orders )", "#,0", "2. Umumiy"),
    ("Processing buyurtmalar", 'CALCULATE ( COUNTROWS ( fact_orders ), fact_orders[status] = "Processing" )', "#,0", "2. Umumiy"),
    ("Tushum o'zgarishi %", "VAR joriy = [Net Revenue]\nVAR oldingi = CALCULATE ( [Net Revenue], DATEADD ( dim_date[Date], -1, MONTH ) )\nRETURN IF ( NOT ISBLANK ( joriy ) && NOT ISBLANK ( oldingi ), DIVIDE ( joriy - oldingi, oldingi ) )", "0.0%", "2. Umumiy"),
    ("Chek oralig'idagi buyurtmalar", "COUNTROWS ( v_order_value_band )", "#,0", "2. Umumiy"),
    ("Chek oralig'i ulushi", "DIVIDE ( [Chek oralig'idagi buyurtmalar], CALCULATE ( [Chek oralig'idagi buyurtmalar], REMOVEFILTERS ( v_order_value_band ) ) )", "0.0%", "2. Umumiy"),
    # 3. Mijozlar (6.2)
    ("Mijozlar", "COUNTROWS ( dim_customer )", "#,0", "3. Mijozlar"),
    ("Xarid qilganlar", 'CALCULATE ( COUNTROWS ( v_customer_rfm ), v_customer_rfm[orders_count] > 0 )', "#,0", "3. Mijozlar"),
    ("Buyurtma bermaganlar", 'CALCULATE ( COUNTROWS ( v_customer_rfm ), v_customer_rfm[orders_count] = 0 )', "#,0", "3. Mijozlar"),
    ("Qayta xarid %", 'DIVIDE ( CALCULATE ( COUNTROWS ( v_customer_rfm ), v_customer_rfm[orders_count] >= 2 ), [Xarid qilganlar] )', "0.0%", "3. Mijozlar"),
    ("RFM mijozlar", "COUNTROWS ( v_customer_rfm )", "#,0", "3. Mijozlar"),
    ("Top 20% tushum ulushi", "VAR xaridorlar = FILTER ( ALL ( v_customer_rfm ), v_customer_rfm[delivered_orders] > 0 )\nVAR k = ROUNDUP ( COUNTROWS ( xaridorlar ) * 0.2, 0 )\nVAR yuqori = TOPN ( k, xaridorlar, v_customer_rfm[net_revenue], DESC, v_customer_rfm[customer_id], ASC )\nRETURN DIVIDE ( SUMX ( yuqori, v_customer_rfm[net_revenue] ), SUMX ( xaridorlar, v_customer_rfm[net_revenue] ) )", "0.0%", "3. Mijozlar"),
    # 4. Mahsulot (6.3)
    ("Mahsulotlar", "COUNTROWS ( dim_product )", "#,0", "4. Mahsulot"),
    ("Sotuvchilar", "COUNTROWS ( dim_seller )", "#,0", "4. Mahsulot"),
    ("A guruh mahsulotlar", 'CALCULATE ( COUNTROWS ( v_product_abc ), v_product_abc[abc_class] = "A" )', "#,0", "4. Mahsulot"),
    ("Chegirma summasi", f"CALCULATE ( SUM ( fact_order_items[discount_amount] ), {D} )", "#,0", "4. Mahsulot"),
    ("Chegirma ulushi", f"DIVIDE ( [Chegirma summasi], CALCULATE ( SUM ( fact_order_items[gross_amount] ), {D} ) )", "0.0%", "4. Mahsulot"),
    ("Tushum ulushi", "DIVIDE ( [Net Revenue], CALCULATE ( [Net Revenue], REMOVEFILTERS ( dim_product ), REMOVEFILTERS ( v_product_abc ) ) )", "0.0%", "4. Mahsulot"),
    ("Yakuniy qatorlar", 'CALCULATE ( COUNTROWS ( fact_order_items ), fact_order_items[status] <> "Processing" )', "#,0", "4. Mahsulot"),
    ("O'rtacha miqdor", 'CALCULATE ( AVERAGE ( fact_order_items[quantity] ), fact_order_items[status] <> "Processing" )', "0.00", "4. Mahsulot"),
    ("Sotuvchi o'rni", "IF ( NOT ISBLANK ( [Net Revenue] ), RANKX ( ALL ( dim_seller ), [Net Revenue], , DESC ) )", "0", "4. Mahsulot"),
    ("Top 5: tushum", "IF ( [Sotuvchi o'rni] <= 5, [Net Revenue] )", "#,0", "4. Mahsulot"),
    ("Top 5: buyurtmalar", "IF ( [Sotuvchi o'rni] <= 5, [Yetkazilgan buyurtmalar] )", "#,0", "4. Mahsulot"),
    ("Top 5: AOV", "IF ( [Sotuvchi o'rni] <= 5, ROUND ( DIVIDE ( [Net Revenue], [Yetkazilgan buyurtmalar] ), 0 ) )", "#,0", "4. Mahsulot"),
    ("Top 8 mahsulot tushumi", "VAR orin = IF ( NOT ISBLANK ( [Net Revenue] ), RANKX ( ALL ( dim_product ), [Net Revenue], , DESC ) )\nRETURN IF ( orin <= 8, [Net Revenue] )", "#,0", "4. Mahsulot"),
    ("Bekor % (qator)", 'DIVIDE ( CALCULATE ( COUNTROWS ( fact_order_items ), fact_order_items[status] IN { "Cancelled", "Returned" } ), [Yakuniy qatorlar] )', "0.0%", "4. Mahsulot"),
    # 5. Bekor (6.4)
    ("Bekor qilingan", 'CALCULATE ( DISTINCTCOUNT ( fact_order_items[order_id] ), fact_order_items[status] = "Cancelled" )', "#,0", "5. Bekor"),
    ("Qaytarilgan", 'CALCULATE ( DISTINCTCOUNT ( fact_order_items[order_id] ), fact_order_items[status] = "Returned" )', "#,0", "5. Bekor"),
    ("Yo'qotilgan summa", 'CALCULATE ( SUM ( fact_order_items[line_total] ), fact_order_items[status] IN { "Cancelled", "Returned" } )', "#,0", "5. Bekor"),
    ("Bekor summasi", 'CALCULATE ( SUM ( fact_order_items[line_total] ), fact_order_items[status] = "Cancelled" )', "#,0", "5. Bekor"),
    ("Qaytarish summasi", 'CALCULATE ( SUM ( fact_order_items[line_total] ), fact_order_items[status] = "Returned" )', "#,0", "5. Bekor"),
    ("Yo'qotish ulushi", "DIVIDE ( [Yo'qotilgan summa], [Net Revenue] + [Yo'qotilgan summa] )", "0.0%", "5. Bekor"),
    # 6. Pul qayerda yo'qolyapti (7-bo'lim, TZ dagi formula)
    ("Platforma bekor %", "CALCULATE ( [Bekor %], REMOVEFILTERS ( dim_customer ), REMOVEFILTERS ( dim_product ), REMOVEFILTERS ( fact_order_items[payment_method], fact_order_items[delivery_type] ) )", "0.0%", "6. Pul qayerda"),
    ("Oraliq yarmi", "2 * SQRT ( DIVIDE ( [Platforma bekor %] * ( 1 - [Platforma bekor %] ), [Yakuniy buyurtmalar] ) )", "0.0%", "6. Pul qayerda"),
    ("Oraliq past", "[Platforma bekor %] - [Oraliq yarmi]", "0.0%", "6. Pul qayerda"),
    ("Oraliq yuqori", "[Platforma bekor %] + [Oraliq yarmi]", "0.0%", "6. Pul qayerda"),
    ("Holat", 'IF ( [Yakuniy buyurtmalar] < 30, "Kam ma\'lumot", IF ( ABS ( [Bekor %] - [Platforma bekor %] ) > [Oraliq yarmi], "Ajralib turadi", "Tasodifiy oraliqda" ) )', "", "6. Pul qayerda"),
    ("Qaytarish foizi qiymati", "SELECTEDVALUE ( 'Qaytarish foizi'[Qaytarish foizi], 0 )", "0", "6. Pul qayerda"),
    ("Qaytarib olinadigan tushum", "[Yo'qotilgan summa] * [Qaytarish foizi qiymati] / 100", "#,0", "6. Pul qayerda"),
    ("Yangi bekor %", "CALCULATE ( [Bekor %], REMOVEFILTERS ( Kesim ) ) * ( 1 - [Qaytarish foizi qiymati] / 100 )", "0.0%", "6. Pul qayerda"),
    # 7. Ma'lumot sifati va SQL = DAX (6-sahifa)
    ("PASS tekshiruvlar", 'CALCULATE ( COUNTROWS ( v_checks ), v_checks[holat] = "PASS" )', "#,0", "7. Sifat"),
    ("FAIL tekshiruvlar", 'CALCULATE ( COUNTROWS ( v_checks ), v_checks[holat] = "FAIL" ) + 0', "#,0", "7. Sifat"),
    ("KPI mosligi", 'FORMAT ( COUNTROWS ( FILTER ( VALUES ( v_kpi[kpi_nomi] ), [SQL = DAX] = "PASS" ) ) + 0, "0" ) & " / " & COUNTROWS ( v_kpi )', "", "7. Sifat"),
    ("Tuzatilgan xatolar", "SUM ( v_dq_report[oldin] ) - SUM ( v_dq_report[keyin] )", "#,0", "7. Sifat"),
    # 8. Rang (A variant): grafikdagi eng katta qiymat(lar) rangli, qolgani kulrang. Ma'lumot o'zgarsa, rang o'zi ko'chadi
    ("Rang: chek oralig'i", "VAR orin = RANKX ( ALLSELECTED ( v_order_value_band[value_band], v_order_value_band[band_order] ), [Chek oralig'idagi buyurtmalar], , DESC )\nRETURN IF ( orin <= 2, \"#2E5597\", \"#9CA3AF\" )", "", "8. Rang"),
    ("Rang: to'lov turi", "VAR orin = RANKX ( ALLSELECTED ( fact_order_items[payment_method] ), [Net Revenue], , DESC )\nRETURN IF ( orin <= 1, \"#2E5597\", \"#9CA3AF\" )", "", "8. Rang"),
    ("Rang: yetkazish turi", "VAR orin = RANKX ( ALLSELECTED ( fact_order_items[delivery_type] ), [Net Revenue], , DESC )\nRETURN IF ( orin <= 1, \"#2E5597\", \"#9CA3AF\" )", "", "8. Rang"),
    ("Rang: shahar tushumi", "VAR orin = RANKX ( ALLSELECTED ( dim_customer[city_group] ), [Net Revenue], , DESC )\nRETURN IF ( orin <= 1, \"#2E5597\", \"#9CA3AF\" )", "", "8. Rang"),
    ("Rang: xarid chastotasi", "VAR orin = RANKX ( ALLSELECTED ( v_customer_rfm[frequency_band], v_customer_rfm[frequency_order] ), [Xarid qilganlar], , DESC )\nRETURN IF ( orin <= 1, \"#2E5597\", \"#9CA3AF\" )", "", "8. Rang"),
    ("Rang: RFM soni", "VAR orin = RANKX ( ALLSELECTED ( v_customer_rfm[segment], v_customer_rfm[segment_order] ), [RFM mijozlar], , DESC )\nRETURN IF ( orin <= 1, \"#2E5597\", \"#9CA3AF\" )", "", "8. Rang"),
    ("Rang: RFM tushumi", "VAR orin = RANKX ( ALLSELECTED ( v_customer_rfm[segment], v_customer_rfm[segment_order] ), [Net Revenue], , DESC )\nRETURN IF ( orin <= 1, \"#2E5597\", \"#9CA3AF\" )", "", "8. Rang"),
    ("Rang: kategoriya tushumi", "VAR orin = RANKX ( ALLSELECTED ( dim_product[category] ), [Net Revenue], , DESC )\nRETURN IF ( orin <= 1, \"#2E5597\", \"#9CA3AF\" )", "", "8. Rang"),
    ("Rang: ABC", "VAR orin = RANKX ( ALLSELECTED ( v_product_abc[abc_class] ), [Tushum ulushi], , DESC )\nRETURN IF ( orin <= 1, \"#2E5597\", \"#9CA3AF\" )", "", "8. Rang"),
    ("Rang: top mahsulot", "VAR orin = RANKX ( ALLSELECTED ( dim_product[product_name] ), [Top 8 mahsulot tushumi], , DESC )\nRETURN IF ( orin <= 1, \"#2E5597\", \"#9CA3AF\" )", "", "8. Rang"),
    ("Rang: oylik buyurtmalar", "VAR orin = RANKX ( ALLSELECTED ( dim_date[Oy], dim_date[OyRaqam] ), [Buyurtmalar], , DESC )\nRETURN IF ( orin <= 1, \"#2E5597\", \"#9CA3AF\" )", "", "8. Rang"),
    ("Rang: shahar yo'qotishi", "VAR orin = RANKX ( ALLSELECTED ( dim_customer[city_group] ), [Yo'qotilgan summa], , DESC )\nRETURN IF ( orin <= 1, \"#B45309\", \"#9CA3AF\" )", "", "8. Rang"),
    ("Rang: kategoriya yo'qotishi", "VAR orin = RANKX ( ALLSELECTED ( dim_product[category] ), [Yo'qotilgan summa], , DESC )\nRETURN IF ( orin <= 1, \"#B45309\", \"#9CA3AF\" )", "", "8. Rang"),
    ("SQL qiymat", "SUM ( v_kpi[qiymat] )", "#,0.##", "7. Sifat"),
    ("DAX qiymat", 'SWITCH ( SELECTEDVALUE ( v_kpi[kpi_nomi] ), "Net Revenue (UZS)", [Net Revenue], "AOV (UZS)", [AOV], "Bekor/qaytarish darajasi (%)", [KPI 3 (%)] )', "#,0.##", "7. Sifat"),
    ("SQL = DAX", 'IF ( HASONEVALUE ( v_kpi[kpi_nomi] ), IF ( ROUND ( [SQL qiymat], 2 ) = ROUND ( [DAX qiymat], 2 ), "PASS", "FAIL" ) )', "", "7. Sifat"),
]


def measure(name, expr, fmt, folder):
    lines = expr.split("\n")
    if len(lines) == 1:
        out = [f"{T}measure {q(name)} = {expr}"]
    else:
        out = [f"{T}measure {q(name)} ="] + [T * 3 + l for l in lines]
    if fmt:
        out.append(f"{T*2}formatString: {fmt}")
    out.append(f"{T*2}displayFolder: {folder}")
    return "\n".join(out) + "\n"


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\r\n") as f:
        f.write(text)


def main():
    tdir = os.path.join(DEF, "tables")
    if os.path.isdir(tdir):
        shutil.rmtree(tdir)
    names = []
    for name, cols in SQL_TABLES.items():
        write(os.path.join(tdir, f"{name}.tmdl"), sql_table(name, cols, RFM_CALC if name == "v_customer_rfm" else ""))
        names.append(name)

    # Sana jadvali (2-hujjat, 4-bo'lim): DAX bilan, "Mark as date table"
    write(os.path.join(tdir, "dim_date.tmdl"), "\n".join([
        "table dim_date",
        f"{T}dataCategory: Time",
        "",
        f"{T}column Date",
        f"{T*2}dataType: dateTime",
        f"{T*2}isKey",
        f"{T*2}formatString: yyyy-mm-dd",
        f"{T*2}summarizeBy: none",
        f"{T*2}sourceColumn: [Date]",
        "",
        f"{T}column Oy",
        f"{T*2}dataType: string",
        f"{T*2}summarizeBy: none",
        f"{T*2}sourceColumn: [Oy]",
        f"{T*2}sortByColumn: OyRaqam",
        "",
        f"{T}column OyRaqam",
        f"{T*2}dataType: int64",
        f"{T*2}isHidden",
        f"{T*2}formatString: 0",
        f"{T*2}summarizeBy: none",
        f"{T*2}sourceColumn: [OyRaqam]",
        "",
        f"{T}column 'Oy nomi'",
        f"{T*2}dataType: string",
        f"{T*2}summarizeBy: none",
        f"{T*2}sourceColumn: [Oy nomi]",
        f"{T*2}sortByColumn: OyRaqam",
        "",
        f"{T}partition dim_date = calculated",
        f"{T*2}mode: import",
        f"{T*2}source =",
        f"{T*4}ADDCOLUMNS (",
        f"{T*4}    CALENDAR ( DATE ( 2026, 1, 1 ), DATE ( 2026, 12, 31 ) ),",
        f'{T*4}    "Oy", FORMAT ( [Date], "yyyy-MM" ),',
        f'{T*4}    "OyRaqam", MONTH ( [Date] ),',
        f'{T*4}    "Oy nomi", SWITCH ( MONTH ( [Date] ), 1, "Yan", 2, "Fev", 3, "Mar", 4, "Apr", 5, "May", 6, "Iyun", 7, "Iyul", 8, "Avg", 9, "Sen", 10, "Okt", 11, "Noy", 12, "Dek" )',
        f"{T*4})",
        "",
    ]) + "\n")
    names.append("dim_date")

    # Kesim tugmasi (7-bo'lim): field parameter, 4 ta kesim
    write(os.path.join(tdir, "Kesim.tmdl"), "\n".join([
        "table Kesim",
        "",
        f"{T}column Kesim",
        f"{T*2}dataType: string",
        f"{T*2}summarizeBy: none",
        f"{T*2}sourceColumn: [Value1]",
        f"{T*2}sortByColumn: 'Kesim tartib'",
        "",
        f"{T*2}relatedColumnDetails",
        f"{T*3}groupByColumn: 'Kesim maydon'",
        "",
        f"{T}column 'Kesim maydon'",
        f"{T*2}dataType: string",
        f"{T*2}isHidden",
        f"{T*2}summarizeBy: none",
        f"{T*2}sourceColumn: [Value2]",
        "",
        f'{T*2}extendedProperty ParameterMetadata = {{"version":3,"kind":2}}',
        "",
        f"{T}column 'Kesim tartib'",
        f"{T*2}dataType: int64",
        f"{T*2}isHidden",
        f"{T*2}formatString: 0",
        f"{T*2}summarizeBy: none",
        f"{T*2}sourceColumn: [Value3]",
        "",
        f"{T}partition Kesim = calculated",
        f"{T*2}mode: import",
        f"{T*2}source =",
        f"{T*4}{{",
        f"{T*4}    ( \"To'lov turi\", NAMEOF ( 'fact_order_items'[payment_method] ), 0 ),",
        f"{T*4}    ( \"Yetkazish turi\", NAMEOF ( 'fact_order_items'[delivery_type] ), 1 ),",
        f"{T*4}    ( \"Shahar guruhi\", NAMEOF ( 'dim_customer'[city_group] ), 2 ),",
        f"{T*4}    ( \"Kategoriya\", NAMEOF ( 'dim_product'[category] ), 3 )",
        f"{T*4}}}",
        "",
    ]) + "\n")
    names.append("Kesim")

    # What-if (7-bo'lim): 0-50%, qadam 5
    write(os.path.join(tdir, "Qaytarish foizi.tmdl"), "\n".join([
        "table 'Qaytarish foizi'",
        "",
        f"{T}column 'Qaytarish foizi'",
        f"{T*2}dataType: int64",
        f"{T*2}formatString: 0",
        f"{T*2}summarizeBy: none",
        f"{T*2}sourceColumn: [Value]",
        "",
        f'{T*2}extendedProperty ParameterMetadata = {{"version":0}}',
        "",
        f"{T}partition 'Qaytarish foizi' = calculated",
        f"{T*2}mode: import",
        f"{T*2}source = GENERATESERIES ( 0, 50, 5 )",
        "",
    ]) + "\n")
    names.append("Qaytarish foizi")

    # O'lchovlar jadvali (8-bo'lim: hamma o'lchov "_Olchovlar" da, papkalar bo'yicha)
    body = ["table _Olchovlar", ""] + [measure(*m) for m in MEASURES] + [
        f"{T}column Qiymat",
        f"{T*2}dataType: string",
        f"{T*2}isHidden",
        f"{T*2}summarizeBy: none",
        f"{T*2}sourceColumn: [Value]",
        "",
        f"{T}partition _Olchovlar = calculated",
        f"{T*2}mode: import",
        f'{T*2}source = {{ "" }}',
        "",
    ]
    write(os.path.join(tdir, "_Olchovlar.tmdl"), "\n".join(body) + "\n")
    names.append("_Olchovlar")

    # Bog'lanishlar: yulduz sxema (8-bo'lim)
    rels = [
        ("foi_customer", "fact_order_items.customer_id", "dim_customer.customer_id", False),
        ("foi_product", "fact_order_items.product_id", "dim_product.product_id", False),
        ("foi_seller", "fact_order_items.seller_id", "dim_seller.seller_id", False),
        ("foi_date", "fact_order_items.order_date", "dim_date.Date", False),
        ("fo_customer", "fact_orders.customer_id", "dim_customer.customer_id", False),
        ("fo_date", "fact_orders.order_date", "dim_date.Date", False),
        ("rfm_customer", "v_customer_rfm.customer_id", "dim_customer.customer_id", True),
        ("abc_product", "v_product_abc.product_id", "dim_product.product_id", True),
        ("seller_summary", "v_seller_summary.seller_id", "dim_seller.seller_id", True),
        ("band_date", "v_order_value_band.order_date", "dim_date.Date", False),
    ]
    rel_txt = []
    for n, f, t, one in rels:
        r = [f"relationship {n}"]
        if one:  # 1:1, filtr ikki tomonga
            r += [f"{T}fromCardinality: one", f"{T}crossFilteringBehavior: bothDirections"]
        r += [f"{T}fromColumn: {f}", f"{T}toColumn: {t}", ""]
        rel_txt.append("\n".join(r))
    write(os.path.join(DEF, "relationships.tmdl"), "\n".join(rel_txt) + "\n")

    # Manba parametrlari: boshqa kompyuterda faqat shularni o'zgartirish kifoya
    write(os.path.join(DEF, "expressions.tmdl"), "\n".join([
        'expression Server = "localhost" meta [IsParameterQuery = true, Type = "Text", IsParameterQueryRequired = true]',
        "",
        'expression Database = "MarketDB" meta [IsParameterQuery = true, Type = "Text", IsParameterQueryRequired = true]',
        "",
    ]) + "\n")

    write(os.path.join(DEF, "model.tmdl"), "\n".join([
        "model Model",
        f"{T}culture: en-US",
        f"{T}defaultPowerBIDataSourceVersion: powerBI_V3",
        f"{T}sourceQueryCulture: ru-RU",
        f"{T}discourageImplicitMeasures",
        f"{T}valueFilterBehavior: independent",
        f"{T}dataAccessOptions",
        f"{T*2}legacyRedirects",
        f"{T*2}returnErrorValuesAsNull",
        "",
        "annotation __PBI_TimeIntelligenceEnabled = 0",
        "",
        'annotation PBI_ProTooling = ["DevMode"]',
        "",
        "ref cultureInfo en-US",
        "",
    ] + [f"ref table {q(n)}" for n in names]) + "\n")
    print("tables:", len(names), "measures:", len(MEASURES), "relationships:", len(rels))


if __name__ == "__main__":
    main()
