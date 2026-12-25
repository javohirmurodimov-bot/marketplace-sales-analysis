"""MarketDB hisobot sahifalari (PBIR) generatori.

Dizayn (2026-12-11 tasdiqlangan, upgrade TZ 8-bo'lim ranglari):
  #1F3864 to'q ko'k - faqat sarlavha, matn, KPI raqamlari (grafikda emas)
  #2E5597 ko'k      - asosiy ma'lumot
  #B45309 to'q sariq - faqat yo'qotish / bekor
  #9CA3AF kulrang   - taqqoslash, Processing, oraliq (doim yozuv bilan)
  Fon #F5F6F8, oq kartalar, tepada to'q ko'k polosa, ostida 6 ta sahifa tugmasi. 1280 x 720.
Ishlatish: python build_report.py  (MarketDB.Report/definition ni qayta yozadi)
"""
import json, os, shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REP = os.path.join(ROOT, "MarketDB.Report")
DEF = os.path.join(REP, "definition")

NAVY, BLUE, ORANGE, ORANGE_L, GRAY = "#1F3864", "#2E5597", "#B45309", "#E3A46B", "#9CA3AF"
TEXT, MUTED, BG, WHITE, LINE = "#1F2937", "#6B7280", "#F5F6F8", "#FFFFFF", "#E5E7EB"
M = "_Olchovlar"
VC = "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/visualContainer/2.0.0/schema.json"

PAGES = [  # (papka nomi, ko'rinadigan nom)
    ("Umumiy", "1. Umumiy"),
    ("Mijozlar", "2. Mijozlar"),
    ("Mahsulot", "3. Mahsulot va sotuvchi"),
    ("Bekor", "4. Bekor va qaytarish"),
    ("PulQayerda", "5. Pul qayerda yo'qolyapti"),
    ("Sifat", "6. Ma'lumot sifati"),
]


# ------------------------------------------------------------ yordamchilar
def lit(v):
    return {"expr": {"Literal": {"Value": v}}}


def s(text):  # matn literal
    return lit("'" + text.replace("'", "''") + "'")


def b(v):
    return lit("true" if v else "false")


def n(v):
    return lit(f"{v}D")


def color(hex_):
    return {"solid": {"color": s(hex_)}}


def meas(name, entity=M):
    return {"Measure": {"Expression": {"SourceRef": {"Entity": entity}}, "Property": name}}


def col(entity, name):
    return {"Column": {"Expression": {"SourceRef": {"Entity": entity}}, "Property": name}}


MLN = 1000000  # pul grafiklarida million (M) birligi
MONEY_MEASURES = {"Net Revenue", "Yo'qotilgan summa", "Top 8 mahsulot tushumi", "Bekor summasi", "Qaytarish summasi"}


def role(projections):
    """Agar rolda Kesim (field parameter) bo'lsa, Power BI uni tanlangan maydonga almashtirishi uchun belgi qo'yiladi."""
    r = {"projections": projections}
    fp = [{"parameterExpr": p["field"], "index": i, "length": 1} for i, p in enumerate(projections)
          if p["queryRef"] == "Kesim.Kesim"]
    if fp:
        r["fieldParameters"] = fp
    return r


def proj(field, display=None, active=False):
    kind = "Measure" if "Measure" in field else "Column"
    ent = field[kind]["Expression"]["SourceRef"]["Entity"]
    prop = field[kind]["Property"]
    p = {"field": field, "queryRef": f"{ent}.{prop}", "nativeQueryRef": prop}
    if display:
        p["displayName"] = display
    if active:
        p["active"] = True
    return p


def container(title=None, subtitle=None, bg=WHITE, border=True):
    o = {"background": [{"properties": {"show": b(True), "color": color(bg), "transparency": n(0)}}]}
    if border:
        o["border"] = [{"properties": {"show": b(True), "color": color(LINE), "radius": n(8)}}]
    if title:
        o["title"] = [{"properties": {"show": b(True), "text": s(title), "fontColor": color(NAVY), "fontSize": n(12),
                                      "bold": b(True), "fontFamily": s("Segoe UI Semibold")}}]
    else:
        o["title"] = [{"properties": {"show": b(False)}}]
    if subtitle:
        o["subTitle"] = [{"properties": {"show": b(True), "text": s(subtitle), "fontColor": color(MUTED), "fontSize": n(9)}}]
    else:  # aks holda Power BI o'zining inglizcha izohini qo'yadi ("X by Y")
        o["subTitle"] = [{"properties": {"show": b(False)}}]
    o["padding"] = [{"properties": {"top": n(8), "bottom": n(6), "left": n(10), "right": n(10)}}]
    return o


class Page:
    def __init__(self, name, display):
        self.name, self.display, self.visuals = name, display, []

    def add(self, visual, x, y, w, h):
        i = len(self.visuals)
        self.visuals.append({
            "$schema": VC,
            "name": f"{self.name.lower()}{i:02d}",
            "position": {"x": x, "y": y, "z": i * 1000, "width": w, "height": h, "tabOrder": i * 1000},
            "visual": visual,
        })


# ------------------------------------------------------------ vizual turlari
def textbox(paragraphs, bg=None):
    v = {"visualType": "textbox", "drillFilterOtherVisuals": True,
         "objects": {"general": [{"properties": {"paragraphs": paragraphs}}]}}
    v["visualContainerObjects"] = container(bg=bg or WHITE, border=bg is None)
    if bg:
        v["visualContainerObjects"]["padding"] = [{"properties": {"top": n(10), "bottom": n(4), "left": n(18), "right": n(10)}}]
    return v


def run(text, size=11, colr=TEXT, bold=False):
    st = {"fontSize": f"{size}pt", "color": colr, "fontFamily": "Segoe UI"}
    if bold:
        st["fontWeight"] = "bold"
    return {"value": text, "textStyle": st}


def card(measure, label, size=22, colr=NAVY):
    return {
        "visualType": "card", "drillFilterOtherVisuals": True,
        "query": {"queryState": {"Values": {"projections": [proj(meas(measure), label)]}}},
        "objects": {
            "labels": [{"properties": {"fontSize": n(size), "color": color(colr), "labelDisplayUnits": n(1),
                                       "fontFamily": s("Segoe UI Semibold")}}],
            "categoryLabels": [{"properties": {"show": b(True), "fontSize": n(10), "color": color(MUTED)}}],
        },
        "visualContainerObjects": container(),
    }


def chart(vtype, category, measures, title, subtitle=None, colors=None, legend=False, labels=True,
          sort=None, units=0, cat_display=None, rang=None, refline=None):
    """category: (entity, column); measures: [(name, display)]; colors: hex yoki {measure: hex}"""
    qs = {"Category": role([proj(col(*category), cat_display, active=True)]),
          "Y": {"projections": [proj(meas(m), d) for m, d in measures]}}
    if units == 0 and any(m in MONEY_MEASURES for m, _ in measures):
        units = MLN  # pul: million birligida
    q = {"queryState": qs}
    if sort:
        field, direction = sort
        q["sortDefinition"] = {"sort": [{"field": field, "direction": direction}]}
    dp = []
    if isinstance(colors, dict):
        for m, c in colors.items():
            dp.append({"properties": {"fill": color(c)}, "selector": {"metadata": f"{M}.{m}"}})
    else:
        dp.append({"properties": {"fill": color(colors or BLUE)}})
    if rang:  # har bir ustun rangi DAX o'lchovidan (conditional formatting, field value)
        dp = [{"properties": {"fill": color(GRAY)}},
              {"properties": {"fill": {"solid": {"color": {"expr": meas(rang)}}}},
               "selector": {"data": [{"dataViewWildcard": {"matchingOption": 1}}]}}]
    objects = {
        "dataPoint": dp,
        "legend": [{"properties": {"show": b(legend), "position": s("Top"), "showTitle": b(False), "fontSize": n(9)}}],
        "categoryAxis": [{"properties": {"showAxisTitle": b(False), "fontSize": n(9), "labelColor": color(MUTED),
                                         "innerPadding": n(18)}}],
        "valueAxis": [{"properties": {"show": b(not labels), "showAxisTitle": b(False), "labelDisplayUnits": n(units),
                                      "gridlineShow": b(False), "fontSize": n(9), "labelColor": color(MUTED)}}],
        "labels": [{"properties": {"show": b(labels), "labelDisplayUnits": n(units), "fontSize": n(9), "color": color(TEXT)}}],
    }
    if vtype == "lineChart":
        objects["lineStyles"] = [{"properties": {"strokeWidth": n(2), "showMarker": b(True), "markerSize": n(4)}}]
        objects["valueAxis"][0]["properties"]["show"] = b(True)
        objects["valueAxis"][0]["properties"]["gridlineShow"] = b(True)
        objects["valueAxis"][0]["properties"]["gridlineColor"] = color("#F0F1F3")
    if refline is not None:  # Y o'qidagi o'zgarmas chiziq; nom va tuzilish Power BI saqlagan fayldan olingan
        objects["y1AxisReferenceLine"] = [{"properties": {"show": b(True), "displayName": s("Platforma"),
                                                         "value": lit(f"{refline}D")}, "selector": {"id": "1"}}]
    return {"visualType": vtype, "drillFilterOtherVisuals": True, "query": q, "objects": objects,
            "visualContainerObjects": container(title, subtitle)}


def donut(category, measure, title, color_map, subtitle=None):
    ent, c = category
    dp = []
    for value, hex_ in color_map.items():
        dp.append({"properties": {"fill": color(hex_)}, "selector": {"data": [{"scopeId": {"Comparison": {
            "ComparisonKind": 0, "Left": col(ent, c), "Right": {"Literal": {"Value": "'" + value + "'"}}}}}]}})
    return {
        "visualType": "donutChart", "drillFilterOtherVisuals": True,
        "query": {"queryState": {"Category": {"projections": [proj(col(ent, c), "Status", active=True)]},
                                 "Y": {"projections": [proj(meas(measure))]}}},
        "objects": {
            "dataPoint": dp,
            "legend": [{"properties": {"show": b(True), "position": s("Right"), "showTitle": b(False), "fontSize": n(9)}}],
            "labels": [{"properties": {"show": b(True), "labelStyle": s("Data value, percent of total"), "fontSize": n(9),
                                       "color": color(TEXT)}}],
            # Halqa markazidagi jami qiymat ("1,2K") o'chiriladi; nom Power BI saqlagan fayldan olingan
            "value": [{"properties": {"show": b(False)}}],
        },
        "visualContainerObjects": container(title, subtitle),
    }


def table(fields, title, subtitle=None, sort=None, widths=None, font=10):
    """fields: [(field_dict, display)]; widths: har bir ustun kengligi (px), fields tartibida"""
    projections = [proj(f, d) for f, d in fields]
    q = {"queryState": {"Values": role(projections)}}
    if sort:
        q["sortDefinition"] = {"sort": [{"field": sort[0], "direction": sort[1]}]}
    return {
        "visualType": "tableEx", "drillFilterOtherVisuals": True, "query": q,
        "objects": {
            "total": [{"properties": {"totals": b(False)}}],
            "values": [{"properties": {"fontSize": n(font), "fontColorPrimary": color(TEXT), "backColorPrimary": color(WHITE),
                                       "backColorSecondary": color("#F9FAFB")}}],
            "columnHeaders": [{"properties": {"fontSize": n(font), "fontColor": color(WHITE), "backColor": color(NAVY),
                                              "bold": b(True)}}],
            "grid": [{"properties": {"gridHorizontal": b(True), "gridHorizontalColor": color(LINE), "rowPadding": n(3)}}],
            "columnWidth": [{"properties": {"value": n(w)}, "selector": {"metadata": p["queryRef"]}}
                            for p, w in zip(projections, widths or [])],
        },
        "visualContainerObjects": container(title, subtitle),
    }


def slicer(category, title, horizontal=False, single_value=False):
    """single_value: what-if uchun bitta qiymatli slayder"""
    return {
        "visualType": "slicer", "drillFilterOtherVisuals": True,
        "query": {"queryState": {"Values": {"projections": [proj(col(*category), active=True)]}}},
        "objects": {
            "data": [{"properties": {"mode": s("Dropdown" if single_value else "Basic")}}],
            "selection": [{"properties": {"singleSelect": b(True), "strictSingleSelect": b(True)}}],
            "general": [{"properties": {"orientation": n(1 if horizontal else 0)}}],
            "header": [{"properties": {"show": b(False)}}],
            "items": [{"properties": {"fontColor": color(TEXT), "fontSize": n(10)}}],
        },
        "visualContainerObjects": container(title),
    }


def nav_button(target, label, current):
    fill = NAVY if current else WHITE
    font = WHITE if current else MUTED
    d = {"id": "default"}
    return {
        "visualType": "actionButton", "drillFilterOtherVisuals": True,
        # "show" holat tanlovchisiz, qolgan xususiyatlar "default" holat uchun yoziladi
        "objects": {
            "icon": [{"properties": {"show": b(False)}}],
            "text": [{"properties": {"show": b(True)}},
                     {"properties": {"text": s(label), "fontColor": color(font), "fontSize": n(9), "bold": b(current),
                                     "fontFamily": s("Segoe UI")}, "selector": d}],
            "fill": [{"properties": {"show": b(True)}},
                     {"properties": {"fillColor": color(fill), "transparency": n(0)}, "selector": d}],
            "outline": [{"properties": {"show": b(True)}},
                        {"properties": {"lineColor": color(NAVY if current else LINE), "roundEdge": n(6)}, "selector": d}],
        },
        "visualContainerObjects": {
            "visualLink": [{"properties": {"show": b(True), "type": s("PageNavigation"), "navigationSection": s(target)}}],
            "title": [{"properties": {"show": b(False)}}],
            "background": [{"properties": {"show": b(False)}}],
        },
    }


# ------------------------------------------------------------ sahifa ramkasi
X0, GAP, W = 16, 12, 1248  # chap chet, oraliq, ichki kenglik


def frame(page, subtitle):
    page.add(textbox([
        {"textRuns": [run("MarketDB  ·  " + page.display, 13, WHITE, True), run("      " + subtitle, 9, "#C9D4E8")]},
    ], bg=NAVY), 0, 0, 1280, 44)
    bw = (W - GAP * 5) / 6
    for i, (pname, pdisp) in enumerate(PAGES):
        page.add(nav_button(pname, pdisp, pname == page.name), round(X0 + i * (bw + GAP)), 52, round(bw), 24)


# Sahifa qatorlari: kartalar, 1-qator grafiklar, 2-qator grafiklar (720 px ga sig'adi)
CY, CH = 86, 70
R1Y, R1H = 168, 262
R2Y, R2H = 442, 262


LOSS_CARDS = {"Bekor %", "Yo'qotilgan summa", "Yo'qotish ulushi"}  # yo'qotishga oid raqamlar to'q sariq


def cards(page, items, y=CY, h=CH):
    k = len(items)
    cw = (W - GAP * (k - 1)) / k
    for i, (m, label) in enumerate(items):
        page.add(card(m, label, colr=ORANGE if m in LOSS_CARDS else NAVY), round(X0 + i * (cw + GAP)), y, round(cw), h)


def row(page, specs, y, h):
    """specs: [(visual, width_weight)] -> kenglik bo'yicha taqsimlanadi"""
    total = sum(w for _, w in specs)
    avail = W - GAP * (len(specs) - 1)
    x = X0
    for i, (v, w) in enumerate(specs):
        width = round(avail * w / total) if i < len(specs) - 1 else X0 + W - x
        page.add(v, x, y, width, h)
        x += width + GAP


# ------------------------------------------------------------ 6 ta sahifa
def build_pages():
    pages = {}
    ST = ("fact_order_items", "status")

    # 1. Umumiy (6.1)
    p = Page(*PAGES[0])
    frame(p, "Biznesda nima bo'lyapti: tushum, chek va buyurtmalar (2026-yil yanvar–oktyabr)")
    cards(p, [("Net Revenue", "Sof tushum (so'm)"), ("AOV", "O'rtacha chek, AOV"), ("Mediana chek", "Mediana chek"),
              ("Bekor %", "Bekor va qaytarish %"), ("Yetkazilgan buyurtmalar", "Yetkazilgan buyurtmalar")])
    row(p, [
        (chart("lineChart", ("dim_date", "Oy"), [("Net Revenue", "Sof tushum")], "Oylik sof tushum",
               "Oktyabrda 14 ta buyurtma hali Processing: oy yakunlanmagan", BLUE, labels=False,
               sort=(col("dim_date", "Oy"), "Ascending")), 3),
        (donut(("fact_orders", "status"), "Buyurtmalar", "Buyurtmalar statusi",
               {"Delivered": BLUE, "Cancelled": ORANGE, "Returned": ORANGE_L, "Processing": GRAY}), 2),
    ], R1Y, R1H)
    row(p, [
        (chart("clusteredColumnChart", ("v_order_value_band", "value_band"), [("Chek oralig'idagi buyurtmalar", "Buyurtmalar")],
               "Chek summasi taqsimoti (yetkazilgan)", "Ko'p buyurtma kichik: mediana AOV dan ancha past",
               BLUE, rang="Rang: chek oralig'i", sort=(col("v_order_value_band", "value_band"), "Ascending")), 5),
        (chart("clusteredBarChart", ("fact_order_items", "payment_method"), [("Net Revenue", "Sof tushum")],
               "To'lov turi bo'yicha tushum", None, BLUE, rang="Rang: to'lov turi", sort=(meas("Net Revenue"), "Descending")), 4),
        (chart("clusteredBarChart", ("fact_order_items", "delivery_type"), [("Net Revenue", "Sof tushum")],
               "Yetkazish turi bo'yicha tushum", None, BLUE, rang="Rang: yetkazish turi", sort=(meas("Net Revenue"), "Descending")), 3),
    ], R2Y, R2H)
    pages[p.name] = p

    # 2. Mijozlar (6.2)
    p = Page(*PAGES[1])
    frame(p, "Kim xarid qilyapti: xaridorlar, qayta xarid, RFM segmentlar")
    cards(p, [("Mijozlar", "Mijozlar"), ("Xarid qilganlar", "Xarid qilganlar"), ("Buyurtma bermaganlar", "Buyurtma bermaganlar"),
              ("Qayta xarid %", "Qayta xarid % (2+ buyurtma)"), ("Top 20% tushum ulushi", "Top 20% xaridor tushum ulushi")])
    row(p, [
        (chart("clusteredBarChart", ("dim_customer", "city_group"), [("Net Revenue", "Sof tushum")],
               "Shahar guruhlari bo'yicha tushum", "30 tadan kam yakuniy buyurtmali shaharlar \"Boshqa shaharlar\" da",
               BLUE, rang="Rang: shahar tushumi", sort=(meas("Net Revenue"), "Descending")), 1),
        (chart("clusteredColumnChart", ("v_customer_rfm", "frequency_band"), [("Xarid qilganlar", "Mijozlar")],
               "Xarid chastotasi", "Necha mijoz necha marta buyurtma bergan", BLUE,
               rang="Rang: xarid chastotasi", sort=(col("v_customer_rfm", "frequency_band"), "Ascending")), 1),
        (chart("clusteredColumnChart", ("v_customer_rfm", "registration_year"), [("Buyurtma bermaganlar", "Mijozlar")],
               "Buyurtma bermaganlar, ro'yxat yili bo'yicha", None, GRAY,
               sort=(col("v_customer_rfm", "registration_year"), "Ascending")), 1),
    ], R1Y, R1H)
    row(p, [
        (chart("clusteredBarChart", ("v_customer_rfm", "segment"), [("RFM mijozlar", "Mijozlar")],
               "RFM segmentlar: mijozlar soni", None, BLUE,
               rang="Rang: RFM soni", sort=(col("v_customer_rfm", "segment"), "Ascending")), 1),
        (chart("clusteredBarChart", ("v_customer_rfm", "segment"), [("Net Revenue", "Sof tushum")],
               "RFM segmentlar: sof tushum", "Faqat yetkazilgan buyurtmalar, hisob sanasi 2026-10-31", BLUE, rang="Rang: RFM tushumi", sort=(col("v_customer_rfm", "segment"), "Ascending")), 1),
    ], R2Y, R2H)
    pages[p.name] = p

    # 3. Mahsulot va sotuvchi (6.3)
    p = Page(*PAGES[2])
    frame(p, "Nima sotilyapti: kategoriyalar, ABC, chegirma va sotuvchilar")
    cards(p, [("Mahsulotlar", "Mahsulotlar"), ("Sotuvchilar", "Sotuvchilar"), ("A guruh mahsulotlar", "A guruhdagi mahsulotlar"),
              ("Chegirma summasi", "Chegirmaga ketgan summa"), ("Chegirma ulushi", "Chegirma, chegirmagacha summadan %")])
    row(p, [
        (chart("clusteredBarChart", ("dim_product", "category"), [("Net Revenue", "Sof tushum")],
               "Kategoriyalar bo'yicha sof tushum", None, BLUE, rang="Rang: kategoriya tushumi", sort=(meas("Net Revenue"), "Descending")), 4),
        (chart("clusteredColumnChart", ("v_product_abc", "abc_class"), [("Tushum ulushi", "Tushum ulushi")],
               "ABC: tushum ulushi", "A: 80% gacha, B: 95% gacha, C: qolgani", BLUE,
               rang="Rang: ABC", sort=(col("v_product_abc", "abc_class"), "Ascending")), 3),
        (table([(col("fact_order_items", "discount_percent"), "Chegirma %"), (meas("Yakuniy qatorlar"), "Qatorlar"),
                (meas("O'rtacha miqdor"), "O'rtacha miqdor"), (meas("Bekor % (qator)"), "Bekor %")],
               "Chegirma darajasi bo'yicha", "Kuzatuv, sabab-oqibat emas",
               (col("fact_order_items", "discount_percent"), "Ascending")), 3),
    ], R1Y, R1H)
    row(p, [
        (table([(col("dim_seller", "seller_name"), "Sotuvchi"), (col("v_seller_summary", "category"), "Kategoriya"),
                (col("v_seller_summary", "rating_text"), "Reyting"), (meas("Top 5: buyurtmalar"), "Buyurtmalar"),
                (meas("Top 5: AOV"), "AOV"), (meas("Top 5: tushum"), "Sof tushum")],
               "Top-5 sotuvchi", "Bekor % ko'rsatilmaydi: bitta buyurtmada bir nechta sotuvchi bo'ladi",
               (meas("Top 5: tushum"), "Descending")), 1),
        (chart("clusteredBarChart", ("dim_product", "product_name"), [("Top 8 mahsulot tushumi", "Sof tushum")],
               "Top-8 mahsulot", None, BLUE, rang="Rang: top mahsulot", sort=(meas("Top 8 mahsulot tushumi"), "Descending")), 1),
    ], R2Y, R2H)
    pages[p.name] = p

    # 4. Bekor va qaytarish (6.4)
    p = Page(*PAGES[3])
    frame(p, "Qancha pul yo'qoldi: bekor qilingan va qaytarilgan buyurtmalar")
    cards(p, [("Bekor %", "KPI 3: bekor va qaytarish %"), ("Bekor qilingan", "Bekor qilingan"), ("Qaytarilgan", "Qaytarilgan"),
              ("Yo'qotilgan summa", "Yo'qotilgan summa (so'm)"), ("Yo'qotish ulushi", "Mumkin bo'lgan tushumdagi ulushi")])
    row(p, [
        (chart("clusteredColumnChart", ("dim_date", "Oy"), [("Buyurtmalar", "Buyurtmalar")], "Oylar bo'yicha buyurtmalar",
               None, BLUE, rang="Rang: oylik buyurtmalar", sort=(col("dim_date", "Oy"), "Ascending")), 1),
        (chart("lineChart", ("dim_date", "Oy"), [("Bekor %", "Bekor %")], "Oylar bo'yicha bekor %",
               "Processing hisobga olinmaydi; chiziq: platforma 22,0%", ORANGE, labels=False, refline=0.2201, sort=(col("dim_date", "Oy"), "Ascending")), 1),
    ], R1Y, R1H)
    row(p, [
        (chart("clusteredBarChart", ("dim_customer", "city_group"), [("Yo'qotilgan summa", "Yo'qotilgan")],
               "Shahar guruhlari: yo'qotilgan summa", None, ORANGE, rang="Rang: shahar yo'qotishi", sort=(meas("Yo'qotilgan summa"), "Descending")), 1),
        (chart("clusteredBarChart", ("fact_order_items", "payment_method"),
               [("Bekor summasi", "Bekor qilingan"), ("Qaytarish summasi", "Qaytarilgan")],
               "To'lov turi: bekor va qaytarish", None, {"Bekor summasi": ORANGE, "Qaytarish summasi": ORANGE_L},
               legend=True, sort=(meas("Bekor summasi"), "Descending")), 1),
        (chart("clusteredBarChart", ("dim_product", "category"), [("Yo'qotilgan summa", "Yo'qotilgan")],
               "Kategoriya: yo'qotilgan summa", None, ORANGE, rang="Rang: kategoriya yo'qotishi", sort=(meas("Yo'qotilgan summa"), "Descending")), 1),
    ], R2Y, R2H)
    pages[p.name] = p

    # 5. Pul qayerda yo'qolyapti (7-bo'lim)
    p = Page(*PAGES[4])
    frame(p, "Qaysi segmentda bekor % platforma o'rtachasidan ajralib turadi")
    p.add(slicer(("Kesim", "Kesim"), "Kesim: segmentlarni nima bo'yicha ko'ramiz", horizontal=True), X0, CY, 560, 80)
    p.add(slicer(("Qaytarish foizi", "Qaytarish foizi"), "What-if: qaytariladigan %", single_value=True), 588, CY, 220, 80)
    cw = (X0 + W - 820 - GAP * 2) / 3
    for i, (m, label) in enumerate([("Platforma bekor %", "Platforma bekor %"), ("Qaytarib olinadigan tushum", "Qaytariladi (so'm)"),
                                    ("Yangi bekor %", "Yangi bekor %")]):
        p.add(card(m, label, size=17), round(820 + i * (cw + GAP)), CY, round(cw), 80)
    K = col("Kesim", "Kesim")
    row(p, [
        (table([(K, "Segment"), (meas("Yakuniy buyurtmalar"), "Yakuniy buyurtmalar"), (meas("Bekor %"), "Bekor %"),
                (meas("Oraliq past"), "Oraliq: past"), (meas("Oraliq yuqori"), "Oraliq: yuqori"),
                (meas("Yo'qotilgan summa"), "Yo'qotilgan summa"), (meas("Holat"), "Holat")],
               "Segmentlar (yo'qotilgan summa bo'yicha)",
               "Oraliq = platforma % ± 2·√(p(1−p)/n); n < 30 bo'lsa \"Kam ma'lumot\"",
               (meas("Yo'qotilgan summa"), "Descending"), widths=[150, 86, 66, 74, 80, 118, 128], font=9), 3),
        (chart("clusteredBarChart", ("Kesim", "Kesim"),
               [("Oraliq past", "Oraliq: past"), ("Bekor %", "Bekor %"), ("Oraliq yuqori", "Oraliq: yuqori")],
               "Bekor % va tasodifiy oraliq", "Kulrang: oraliq chegaralari", {"Oraliq past": GRAY, "Bekor %": ORANGE,
                                                                             "Oraliq yuqori": GRAY},
               legend=True, sort=(meas("Bekor %"), "Descending")), 2),
    ], 176, 316)
    tw = (W - GAP * 2) / 3
    # Topilma → tavsiya: muallif tasdiqlagan matn (2026-12-11). Raqamlar SQL va shu hisobotdan.
    TOPILMALAR = [
        ("1. Yo'qotish platformaga xos",
         "235,7 mln so'm (mumkin bo'lgan tushumning 19,7%) yo'qolgan; 24 segmentdan hech biri ajralib turmaydi.",
         "Bitta segmentga emas, umumiy jarayonga (tasdiqlash, yetkazish) ishlash.",
         "What-if: 20% saqlansa +47,1 mln so'm, KPI 3 22,0% → 17,6%."),
        ("2. Pilotni pul ko'p joydan boshlash",
         "Toshkent yo'qotishning 47%, maishiy texnika 34% (tushumi 21%).",
         "Toshkentda maishiy texnika buyurtmasini yetkazishdan oldin qo'ng'iroq bilan tasdiqlash.",
         "O'lchash: pilotdan oldin va keyin bekor % va yo'qotilgan summa."),
        ("3. Sabab noma'lum",
         "Ma'lumotda bekor qilish sababi va yetkazilgan sana yo'q; 17 buyurtmada to'lov turi bo'sh.",
         "Bekor qilish sababini majburiy ro'yxatdan tanlatish, yetkazilgan sanani yozish.",
         "1-2 oyda 1-topilmadagi gipotezani tekshirsa bo'ladi."),
    ]
    for i, (sarlavha, topilma, tavsiya, tasir) in enumerate(TOPILMALAR):
        p.add(textbox([
            {"textRuns": [run(sarlavha, 12, NAVY, True)]},
            {"textRuns": [run("Topilma: ", 10, NAVY, True), run(topilma, 10, TEXT)]},
            {"textRuns": [run("Tavsiya: ", 10, NAVY, True), run(tavsiya, 10, TEXT)]},
            {"textRuns": [run(tasir, 9, MUTED)]},
        ]), round(X0 + i * (tw + GAP)), 508, round(tw), 200)
    pages[p.name] = p

    # 6. Ma'lumot sifati
    p = Page(*PAGES[5])
    frame(p, "Raqamlarga ishonsa bo'ladimi: tozalash, avtomatik tekshiruv, SQL = DAX")
    cards(p, [("PASS tekshiruvlar", "PASS tekshiruvlar (SQL)"), ("FAIL tekshiruvlar", "FAIL tekshiruvlar"),
              ("KPI mosligi", "KPI: SQL = DAX")])
    row(p, [
        (table([(col("v_dq_report", "band"), "Band"), (col("v_dq_report", "xato"), "Xato"),
                (col("v_dq_report", "oldin"), "Oldin"), (col("v_dq_report", "keyin"), "Keyin"),
                (col("v_dq_report", "natija"), "Natija")],
               "Tozalashdan oldin va keyin (15 band)", "Asl jadvallar o'zgarmagan; tozalash dbo.*_clean VIEW larida",
               (col("v_dq_report", "xato"), "Ascending"), widths=[44, 250, 54, 54, 128], font=9), 5),
        (table([(col("v_checks", "guruh"), "Guruh"), (col("v_checks", "tekshiruv"), "Tekshiruv"),
                (col("v_checks", "natija"), "Natija"), (col("v_checks", "kutilgan"), "Kutilgan"),
                (col("v_checks", "holat"), "Holat")],
               "Avtomatik tekshiruv (mart.v_checks)", "30 ta tekshiruv, SQL da hisoblanadi", (col("v_checks", "tekshiruv"), "Ascending"), widths=[104, 318, 82, 82, 54], font=9), 6),
    ], R1Y, 300)
    p.add(table([(col("v_kpi", "kpi_nomi"), "KPI"), (meas("SQL qiymat"), "SQL"), (meas("DAX qiymat"), "Power BI (DAX)"),
                 (meas("SQL = DAX"), "Holat")],
                "KPI: SQL = DAX", "SQL: mart.v_kpi (05_kpi.sql bilan bir xil); DAX: _Olchovlar",
                (col("v_kpi", "kpi_nomi"), "Ascending"), widths=[300, 180, 180, 90]), X0, 502, 800, 206)
    p.add(textbox([
        {"textRuns": [run("Nega bu sahifa kerak", 12, NAVY, True)]},
        {"textRuns": [run("Har bir KPI ning bitta ta'rifi bor (upgrade TZ, 6-qoida). SQL va Power BI raqami teng "
                          "bo'lsa, hisobotdagi hamma raqam SQL tozalash natijasiga tayanadi.", 10, TEXT)]},
        {"textRuns": [run("Tekshiruvlar SQL da (mart.v_checks); biror narsa o'zgarsa, qayta ishga tushirib "
                          "hech narsa buzilmaganini darhol ko'ramiz.", 10, TEXT)]},
    ]), 828, 502, 436, 206)
    pages[p.name] = p
    return pages


# ------------------------------------------------------------ yozish
def dump(path, obj):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(obj, f, ensure_ascii=True, indent=2)


THEME = {
    "name": "MarketDB",
    "dataColors": [BLUE, ORANGE, GRAY, ORANGE_L, NAVY, "#6B8BC6", "#D97706", "#4B5563"],
    "foreground": TEXT, "foregroundNeutralSecondary": MUTED, "foregroundNeutralTertiary": GRAY,
    "background": WHITE, "backgroundLight": BG, "backgroundNeutral": LINE,
    "tableAccent": NAVY, "good": BLUE, "neutral": GRAY, "bad": ORANGE,
    "textClasses": {
        "callout": {"fontFace": "Segoe UI Semibold", "fontSize": 22, "color": NAVY},
        "title": {"fontFace": "Segoe UI Semibold", "fontSize": 12, "color": NAVY},
        "header": {"fontFace": "Segoe UI Semibold", "fontSize": 12, "color": NAVY},
        "label": {"fontFace": "Segoe UI", "fontSize": 10, "color": TEXT},
    },
}


def main():
    pages = build_pages()
    pdir = os.path.join(DEF, "pages")
    if os.path.isdir(pdir):
        shutil.rmtree(pdir)
    for name, page in pages.items():
        dump(os.path.join(pdir, name, "page.json"), {
            "$schema": "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/page/2.0.0/schema.json",
            "name": name, "displayName": page.display, "displayOption": "FitToPage", "height": 720, "width": 1280,
            "objects": {"background": [{"properties": {"color": color(BG), "transparency": n(0)}}]},
        })
        for v in page.visuals:
            dump(os.path.join(pdir, name, "visuals", v["name"], "visual.json"), v)
    dump(os.path.join(pdir, "pages.json"), {
        "$schema": "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/pagesMetadata/1.1.0/schema.json",
        "pageOrder": [n_ for n_, _ in PAGES], "activePageName": PAGES[0][0]})

    # Mavzu (tema) fayli va report.json
    dump(os.path.join(REP, "StaticResources", "RegisteredResources", "MarketDB_tema.json"), THEME)
    rpath = os.path.join(DEF, "report.json")
    with open(rpath, encoding="utf-8") as f:
        report = json.load(f)
    base = report["themeCollection"]["baseTheme"]
    report["themeCollection"]["customTheme"] = {"name": "MarketDB_tema.json",
                                               "reportVersionAtImport": base["reportVersionAtImport"],
                                               "type": "RegisteredResources"}
    pk = [r for r in report["resourcePackages"] if r["type"] != "RegisteredResources"]
    pk.append({"name": "RegisteredResources", "type": "RegisteredResources",
               "items": [{"name": "MarketDB_tema.json", "path": "MarketDB_tema.json", "type": "CustomTheme"}]})
    report["resourcePackages"] = pk
    dump(rpath, report)
    print("sahifalar:", len(pages), "vizuallar:", sum(len(p.visuals) for p in pages.values()))


if __name__ == "__main__":
    main()
