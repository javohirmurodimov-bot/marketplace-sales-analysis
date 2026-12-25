// MarketDB taqdimoti, editorial dizayn (presentation-design skill).
// P1 oq asosiy fon, to'q ko'k maydonlar; grafik ranglari dashboard (A variant) bilan bir xil; P2 Cambria (sarlavha, raqamlar) + Calibri (matn);
// P3 to'q sariq faqat yo'qotilgan pul; P4 motiv: nuqtali ingichka chiziq; P5 to'rsiz neytral grafiklar.
// Raqamlar SQL (mart VIEW lari) va Power BI dan tekshirilgan, 2026-12-11.
const pptxgen = require("pptxgenjs");
const { applyTheme } = require(process.argv[3] + "/scripts/apply_theme.js");

const THEME = {
  name: "MarketDB Editorial", headFontFace: "Cambria", bodyFontFace: "Calibri",
  colors: { dk1: "1F2937", lt1: "FFFFFF", dk2: "1F3864", lt2: "F3F4F6", accent1: "6B7280", accent2: "B45309",
            accent3: "9CA3AF", accent4: "E3A46B", accent5: "2E5597", accent6: "4B5563", hlink: "2E5597", folHlink: "6B7280" },
};
const HEX = { navy: "1F3864", blue: "2E5597", neutral: "9CA3AF", orange: "B45309", orangeL: "E3A46B", muted: "6B7280", text: "1F2937", hair: "D1D5DB" };
const W = 13.333, H = 7.5;

const pres = new pptxgen();
pres.layout = "LAYOUT_WIDE";
pres.theme = { headFontFace: THEME.headFontFace, bodyFontFace: THEME.bodyFontFace };
pres.author = "Murodimov Javoxir";
pres.title = "MarketDB: pul qayerda yo'qolyapti";
const C = pres.SchemeColor;
const HEAD = THEME.headFontFace, BODY = THEME.bodyFontFace;

// ------------------------------------------------------------ layoutlar
const footer = [
  { text: { text: "MarketDB", options: { x: 0.6, y: 7.0, w: 3, h: 0.3, fontSize: 10, color: C.accent3, margin: 0, fontFace: BODY } } },
];
pres.defineSlideMaster({ // muqova va yakun: chapda 63% to'q ko'k maydon
  title: "MB_COVER", background: { color: C.background1 },
  objects: [
    { rect: { x: 0, y: 0, w: 8.4, h: H, fill: { color: C.text2 }, line: { type: "none" } } },
    { placeholder: { options: { name: "title", type: "title", x: 0.8, y: 1.4, w: 7.0, h: 3.0, fontSize: 54, bold: true, color: C.background1, valign: "bottom", align: "left", margin: 0, fontFace: HEAD, lineSpacingMultiple: 0.9 }, text: "" } },
  ],
});
pres.defineSlideMaster({ // oddiy kontent: sarlavha chap yuqorida
  title: "MB_CONTENT", background: { color: C.background1 },
  objects: [
    { placeholder: { options: { name: "title", type: "title", x: 0.6, y: 0.4, w: 12.1, h: 0.9, fontSize: 30, bold: true, color: C.text2, valign: "top", align: "left", margin: 0, fontFace: HEAD }, text: "" } },
    ...footer,
  ],
  slideNumber: { x: 12.2, y: 7.0, w: 0.5, h: 0.3, fontSize: 10, color: C.accent3, align: "right" },
});
pres.defineSlideMaster({ // chapda 35% to'q ko'k ustun, sarlavha o'ngda
  title: "MB_SPLIT", background: { color: C.background1 },
  objects: [
    { rect: { x: 0, y: 0, w: 4.6, h: H, fill: { color: C.text2 }, line: { type: "none" } } },
    { placeholder: { options: { name: "title", type: "title", x: 5.1, y: 0.4, w: 7.6, h: 0.9, fontSize: 30, bold: true, color: C.text2, valign: "top", align: "left", margin: 0, fontFace: HEAD }, text: "" } },
  ],
  slideNumber: { x: 12.2, y: 7.0, w: 0.5, h: 0.3, fontSize: 10, color: C.accent3, align: "right" },
});

// ------------------------------------------------------------ yordamchilar
const T = (s, text, o) => s.addText(text, { isTextBox: true, margin: 0, fontFace: BODY, valign: "top", ...o });
const num = (s, text, o) => T(s, text, { fontFace: HEAD, bold: true, ...o });
// Motiv: nuqta bilan boshlanadigan ingichka chiziq
function dotLine(s, x, y, w, color) {
  s.addShape(pres.shapes.OVAL, { x: x, y: y - 0.06, w: 0.12, h: 0.12, fill: { color }, line: { type: "none" } });
  if (w > 0.2) s.addShape(pres.shapes.LINE, { x: x + 0.12, y: y, w: w - 0.12, h: 0, line: { color, width: 0.75 } });
}
const chartBase = {
  catAxisLabelColor: HEX.muted, valAxisLabelColor: HEX.muted, catAxisLabelFontFace: "+mn-lt", valAxisLabelFontFace: "+mn-lt",
  dataLabelFontFace: "+mn-lt", legendFontFace: "+mn-lt", catAxisLabelFontSize: 13, dataLabelFontSize: 12, dataLabelColor: HEX.text,
  valGridLine: { style: "none" }, catGridLine: { style: "none" }, valAxisHidden: true, catAxisLineShow: false, showValue: true,
};
const chartTitle = (t) => ({ showTitle: true, title: t, titleFontSize: 13, titleColor: HEX.muted, titleFontFace: "+mn-lt" });

// ------------------------------------------------------------ 1. Muqova
pres.addSection({ title: "Kirish" });
let s = pres.addSlide({ masterName: "MB_COVER", sectionTitle: "Kirish" });
s.addText("Pul qayerda yo'qolyapti", { placeholder: "title" });
T(s, "Marketplace savdo tahlili: SQL tozalash, 3 ta KPI va Power BI", { x: 0.8, y: 4.7, w: 7.0, h: 0.9, fontSize: 20, color: "CADCFC" });
T(s, "Murodimov Javoxir  ·  2026-yil dekabr", { x: 0.8, y: 6.65, w: 7.0, h: 0.4, fontSize: 13, color: "AFC0DD" });
dotLine(s, 9.0, 2.55, 1.6, HEX.orange);
num(s, "235,7 mln", { x: 9.0, y: 2.8, w: 4.2, h: 1.1, fontSize: 54, color: C.accent2 });
T(s, "so'm 10 oyda bekor va qaytarishda yo'qolgan: mumkin bo'lgan tushumning 19,7%", { x: 9.0, y: 3.95, w: 3.7, h: 1.2, fontSize: 15, color: C.accent6 });
s.addNotes("Assalomu alaykum. Loyiha: onlayn marketplace ma'lumotini SQL da tozalash, 3 ta KPI va Power BI tahlili. Asosiy savol: pul qayerda yo'qolyapti va nima qilish kerak. O'ngdagi raqam butun taqdimotning markazi: 10 oyda bekor va qaytarishda 235,7 mln so'm yo'qolgan. Hamma raqam SQL va Power BI natijasidan olingan.");

// ------------------------------------------------------------ 2. Ma'lumot va jarayon
pres.addSection({ title: "Ma'lumot va sifat" });
s = pres.addSlide({ masterName: "MB_CONTENT", sectionTitle: "Ma'lumot va sifat" });
s.addText("5 ta kir CSV, 10 oy, bitta savol: pul qayerda yo'qolyapti?", { placeholder: "title" });
const strip = [["1 200", "buyurtma"], ["2 041", "buyurtma qatori"], ["326", "mijoz qatori"], ["65", "mahsulot"], ["12", "sotuvchi"]];
strip.forEach(([v, l], i) => {
  const x = 0.6 + i * 2.5;
  num(s, v, { x, y: 1.55, w: 2.3, h: 0.8, fontSize: i < 2 ? 40 : 32, color: i < 2 ? C.text2 : C.accent1 });
  T(s, l, { x, y: 2.4, w: 2.3, h: 0.4, fontSize: 14, color: C.accent6 });
});
T(s, "2026-yil yanvar–oktyabr. Ichida takrorlar, NULL lar, turlicha yozuvlar va ikki xil sana formati.", { x: 0.6, y: 3.05, w: 9.0, h: 0.4, fontSize: 15, color: C.text1 });
// Jarayon yo'li (motiv): CSV -> dbo -> _clean -> mart -> Power BI
s.addShape(pres.shapes.LINE, { x: 0.9, y: 4.95, w: 10.0, h: 0, line: { color: HEX.hair, width: 1 } });
const steps = [["CSV", "5 ta fayl, BULK INSERT"], ["dbo", "asl jadvallar, o'zgarmaydi"], ["dbo.*_clean", "15 band tozalash, VIEW"], ["mart", "tahlil VIEW lari"], ["Power BI", "6 sahifa, faqat mart"]];
steps.forEach(([a, b], i) => {
  const x = 0.9 + i * 2.5;
  const key = i === 2;
  const lw = i === 4 ? 1.85 : 2.3;
  const d = key ? 0.34 : 0.2;
  s.addShape(pres.shapes.OVAL, { x: x - d / 2, y: 4.95 - d / 2, w: d, h: d, fill: { color: key ? C.text2 : C.background1 }, line: { color: HEX.navy, width: 1.25 } });
  num(s, a, { x: x - 0.1, y: 4.05, w: lw, h: 0.5, fontSize: key ? 22 : 18, color: C.text2 });
  T(s, b, { x: x - 0.1, y: 5.3, w: lw, h: 0.7, fontSize: 14, color: C.accent6 });
});
T(s, "Tozalash faqat SQL da, Power Query da hech narsa tuzatilmaydi.", { x: 0.6, y: 6.35, w: 9.0, h: 0.4, fontSize: 14, italic: true, color: C.accent6 });
s.addNotes("Ma'lumot: 5 ta CSV. Ustoz TZ si bo'yicha asl jadvallar o'zgartirilmaydi, tozalash dbo.*_clean VIEW larida. Upgrade uchun mart sxemasi ham VIEW lardan iborat. Power BI faqat mart ni o'qiydi.\nSavol: nega Import Flat File emas? Javob: wizard matn boshidagi bo'sh joylarni jimgina o'chirib, C2 va C4 xatolarining bir qismini yo'qotadi; BULK INSERT CSV ni o'zgarishsiz yuklaydi.");

// ------------------------------------------------------------ 3. Tozalash
s = pres.addSlide({ masterName: "MB_CONTENT", sectionTitle: "Ma'lumot va sifat" });
s.addText("14 xil xato topildi va hammasi SQL da tuzatildi", { placeholder: "title" });
const bands = ["O1 status", "I2 chegirma bo'sh", "C3 telefon formati", "O2 to'lov turi", "I1 narx bo'sh", "C2 ism", "C6 shahar", "O3 sana formati", "C4 email", "C5 jins", "C1 takror", "P1 kategoriya", "P3 nom", "P2 brend"];
const counts = [132, 88, 87, 63, 62, 38, 30, 20, 13, 11, 6, 6, 6, 5];
s.addChart(pres.charts.BAR, [{ name: "Xatolar", labels: bands, values: counts }], {
  x: 0.5, y: 1.45, w: 7.6, h: 5.45, barDir: "bar", chartColors: [HEX.neutral], dataLabelPosition: "outEnd",
  showLegend: false, catAxisOrientation: "maxMin", barGapWidthPct: 40, ...chartBase, catAxisLabelFontSize: 12,
  ...chartTitle("Tozalashdan oldin topilgan xatolar soni; keyin: 0"),
});
num(s, "567", { x: 8.7, y: 1.45, w: 4.0, h: 1.3, fontSize: 88, color: C.text2 });
T(s, "xato holati topildi va tuzatildi; asl jadvallarga UPDATE yoki DELETE yozilmadi", { x: 8.7, y: 2.8, w: 3.9, h: 0.9, fontSize: 15, color: C.accent6 });
dotLine(s, 8.7, 4.05, 3.9, HEX.navy);
T(s, [
  { text: "Tuzoq: sana. ", options: { bold: true, color: C.text2 } },
  { text: "COALESCE(120, 104) 04.01.2026 ni 1-aprel deb o'qiydi va xato bermaydi. Format avval LIKE bilan aniqlanadi.", options: { color: C.text1 } },
], { x: 8.7, y: 4.3, w: 3.9, h: 1.2, fontSize: 14 });
T(s, [
  { text: "Tuzoq: bo'sh joy. ", options: { bold: true, color: C.text2 } },
  { text: "SQL Server 'Delivered ' va 'Delivered' ni teng deb biladi; sanashda oxiriga '|' qo'shildi.", options: { color: C.text1 } },
], { x: 8.7, y: 5.6, w: 3.9, h: 1.2, fontSize: 14 });
s.addNotes("Har bir band avval SELECT bilan topildi, keyin VIEW da tuzatildi. Sonlar Ilova B bilan mos: masalan, status 132, telefon formati 87. Bo'sh telefon (13) va email (31) TZ bo'yicha to'ldirilmaydi, faqat belgilanadi.\nIkki tuzoq himoyada aytiladi: sana formati va oxiridagi bo'sh joy.");

// ------------------------------------------------------------ 4. Ishonch
s = pres.addSlide({ masterName: "MB_CONTENT", sectionTitle: "Ma'lumot va sifat" });
s.addText("Raqamlarga ishonsa bo'ladi: hammasi avtomatik tekshiriladi", { placeholder: "title" });
num(s, "76 / 76", { x: 0.6, y: 1.55, w: 7.0, h: 1.9, fontSize: 110, color: C.text2 });
T(s, "avtomatik tekshiruv PASS: 01–14 SQL fayllar bo'sh bazada noldan ishga tushirildi", { x: 0.6, y: 3.55, w: 6.2, h: 0.9, fontSize: 16, color: C.accent6 });
dotLine(s, 8.2, 1.9, 4.5, HEX.navy);
num(s, "3 / 3", { x: 8.2, y: 2.05, w: 4.5, h: 0.9, fontSize: 54, color: C.text2 });
T(s, "KPI: SQL va Power BI (DAX) qiymati teng", { x: 8.2, y: 2.95, w: 4.5, h: 0.4, fontSize: 15, color: C.accent6 });
dotLine(s, 8.2, 3.75, 4.5, HEX.navy);
num(s, "0", { x: 8.2, y: 3.9, w: 4.5, h: 0.9, fontSize: 54, color: C.text2 });
T(s, "yetim yozuv: har bir ID o'lcham jadvalida bor", { x: 8.2, y: 4.8, w: 4.5, h: 0.4, fontSize: 15, color: C.accent6 });
s.addShape(pres.shapes.RECTANGLE, { x: 0, y: 5.55, w: W, h: 1.3, fill: { color: C.background2 }, line: { type: "none" } });
const checks = ["Qatorlar soni: 326 / 12 / 65 / 1 200 / 2 041", "Tozalashdan oldingi xatolar Ilova B bilan aynan bir xil", "Oy, kategoriya, sotuvchi, shahar yig'indisi = KPI 1", "Buyurtma bergan + bermagan = 320 mijoz"];
checks.forEach((c, i) => {
  const x = 0.6 + (i % 2) * 6.2, y = 5.8 + Math.floor(i / 2) * 0.45;
  s.addShape(pres.shapes.OVAL, { x, y: y + 0.09, w: 0.12, h: 0.12, fill: { color: C.text2 }, line: { type: "none" } });
  T(s, c, { x: x + 0.3, y, w: 5.7, h: 0.35, fontSize: 15, color: C.text1 });
});
s.addNotes("Bitta so'rov (mart.v_checks) hamma tekshiruvni ishlatib PASS/FAIL beradi. Power BI ning 6-sahifasida SQL va DAX dagi KPI lar yonma-yon.\nSavol: raqamlaringiz to'g'riligini qanday bilasiz? Javob: avtomatik tekshiruv, yig'indilar KPI ga teng, SQL dagi KPI Power BI dagi bilan bir xil.");

// ------------------------------------------------------------ 5. KPI va mediana
pres.addSection({ title: "KPI va topilmalar" });
s = pres.addSlide({ masterName: "MB_CONTENT", sectionTitle: "KPI va topilmalar" });
s.addText("O'rtacha chek 1 mln, lekin oddiy buyurtma 420 ming", { placeholder: "title" });
T(s, "O'rtacha chek, AOV (KPI 2)", { x: 0.6, y: 1.55, w: 5, h: 0.35, fontSize: 14, color: C.accent6 });
num(s, "1 037 860", { x: 0.6, y: 1.9, w: 5.2, h: 0.8, fontSize: 40, color: C.accent1 });
dotLine(s, 0.6, 3.0, 4.6, HEX.navy);
T(s, "Mediana chek: oddiy buyurtma", { x: 0.6, y: 3.2, w: 5, h: 0.35, fontSize: 14, color: C.accent6 });
num(s, "420 000", { x: 0.6, y: 3.5, w: 5.4, h: 1.4, fontSize: 88, color: C.text2 });
T(s, "AOV dan 2,5 baravar kichik: qimmat buyurtmalar o'rtachani yuqoriga tortadi", { x: 0.6, y: 4.95, w: 4.8, h: 0.8, fontSize: 15, color: C.text1 });
s.addChart(pres.charts.BAR, [{ name: "Buyurtmalar", labels: ["0–200 ming", "200–500 ming", "500 ming–1 mln", "1–2 mln", "2–5 mln", "5 mln+"], values: [264, 242, 191, 124, 70, 34] }], {
  x: 6.3, y: 1.45, w: 6.4, h: 4.4, barDir: "col", chartColors: [HEX.neutral, HEX.neutral, HEX.neutral, HEX.neutral, HEX.neutral, HEX.blue],
  dataLabelPosition: "outEnd", showLegend: false, barGapWidthPct: 35, ...chartBase, catAxisLabelFontSize: 12,
  ...chartTitle("Yetkazilgan buyurtmalar, chek summasi bo'yicha"),
});
T(s, [{ text: "34 ta buyurtma", options: { bold: true, color: C.text2 } }, { text: " (3,7%) tushumning 34,4% ini beradi", options: { color: C.text1 } }], { x: 9.2, y: 2.05, w: 3.5, h: 0.7, fontSize: 14 });
s.addShape(pres.shapes.LINE, { x: 0.6, y: 6.15, w: 12.1, h: 0, line: { color: HEX.hair, width: 0.75 } });
T(s, [
  { text: "Sof tushum (KPI 1)  ", options: { color: C.accent6 } }, { text: "960 020 900 so'm", options: { bold: true, color: C.text2 } },
  { text: "        AOV (KPI 2)  ", options: { color: C.accent6 } }, { text: "1 037 860", options: { bold: true, color: C.text2 } },
  { text: "        Bekor va qaytarish (KPI 3)  ", options: { color: C.accent6 } }, { text: "22,01%", options: { bold: true, color: C.accent2 } },
], { x: 0.6, y: 6.3, w: 12.1, h: 0.4, fontSize: 15 });
s.addNotes("KPI ta'riflari ustoz TZ sidagidek: tushum faqat Delivered, AOV = tushum / yetkazilgan buyurtmalar, KPI 3 da Processing hisobga olinmaydi. AOV qimmat buyurtmalar sababli yuqori: shuning uchun upgrade TZ bo'yicha mediana ham ko'rsatiladi.");

// ------------------------------------------------------------ 6. O'sish va konsentratsiya
s = pres.addSlide({ masterName: "MB_CONTENT", sectionTitle: "KPI va topilmalar" });
s.addText("Buyurtmalar ikki baravar o'sdi, tushum oz guruhga tayanadi", { placeholder: "title" });
s.addChart(pres.charts.LINE, [{ name: "Buyurtmalar", labels: ["Yan", "Fev", "Mar", "Apr", "May", "Iyun", "Iyul", "Avg", "Sen", "Okt"], values: [81, 63, 104, 103, 116, 131, 153, 154, 165, 130] }], {
  x: 0.5, y: 1.45, w: 8.3, h: 5.3, chartColors: [HEX.blue], lineSize: 2.5, lineDataSymbol: "circle", lineDataSymbolSize: 8,
  dataLabelPosition: "t", showLegend: false, ...chartBase, valAxisMinVal: 0,
  ...chartTitle("Oylar bo'yicha buyurtmalar; oktyabrda 14 tasi hali Processing"),
});
num(s, "67,2%", { x: 9.3, y: 1.5, w: 3.6, h: 1.1, fontSize: 60, color: C.text2 });
T(s, "tushum top 20% xaridordan: 49 kishi", { x: 9.3, y: 2.6, w: 3.5, h: 0.4, fontSize: 15, color: C.accent6 });
dotLine(s, 9.3, 3.35, 3.4, HEX.navy);
num(s, "63,7%", { x: 9.3, y: 3.55, w: 3.6, h: 0.8, fontSize: 40, color: C.text2 });
T(s, "tushum 2 kategoriyadan: elektronika va maishiy texnika", { x: 9.3, y: 4.35, w: 3.5, h: 0.7, fontSize: 15, color: C.accent6 });
dotLine(s, 9.3, 5.35, 3.4, HEX.navy);
num(s, "77,7%", { x: 9.3, y: 5.5, w: 3.6, h: 0.6, fontSize: 28, color: C.text2 });
T(s, "xaridor qayta xarid qilgan; 60 mijoz hech buyurtma bermagan", { x: 9.3, y: 6.1, w: 3.5, h: 0.7, fontSize: 14, color: C.accent6 });
s.addNotes("Yanvarda 81, sentyabrda 165 buyurtma. Oktyabr oxirgi oy, 14 ta buyurtma hali Processing.\nSavol: nega kohorta yo'q? Javob: xaridorlarning ko'pi 2026-yildan oldin ro'yxatdan o'tgan, ma'lumot esa yanvardan boshlanadi; kohorta noto'g'ri manzara berardi.");

// ------------------------------------------------------------ 7. Topilma 1
s = pres.addSlide({ masterName: "MB_SPLIT", sectionTitle: "KPI va topilmalar" });
s.addText("Yo'qotish platformaga xos, bitta segmentga emas", { placeholder: "title" });
T(s, "Topilma 1", { x: 0.6, y: 0.5, w: 3.6, h: 0.4, fontSize: 14, color: "AFC0DD" });
num(s, "0 / 24", { x: 0.6, y: 1.5, w: 3.8, h: 1.4, fontSize: 80, color: C.background1 });
T(s, "segment platforma o'rtachasidan ajralib turadi: 23 tasi tasodifiy oraliqda, 1 tasida ma'lumot kam", { x: 0.6, y: 2.95, w: 3.5, h: 1.3, fontSize: 15, color: "E5ECF6" });
dotLine(s, 0.6, 4.65, 3.4, HEX.orangeL);
num(s, "235,7 mln", { x: 0.6, y: 4.85, w: 3.8, h: 0.9, fontSize: 40, color: C.accent4 });
T(s, "so'm yo'qolgan: mumkin bo'lgan tushumning 19,7%", { x: 0.6, y: 5.75, w: 3.5, h: 0.8, fontSize: 15, color: "E5ECF6" });
s.addChart(pres.charts.BAR, [{ name: "Bekor %", labels: ["Maishiy texnika", "Kiyim", "Poyabzal", "Uy-ro'zg'or", "Elektronika", "Go'zallik", "Sport", "Bolalar uchun"], values: [28.24, 24.43, 24.17, 22.96, 21.36, 21.19, 19.91, 19.09] }], {
  x: 5.0, y: 1.45, w: 7.8, h: 5.3, barDir: "bar", chartColors: [HEX.neutral], dataLabelPosition: "outEnd", dataLabelFormatCode: "0.0\"%\"",
  showLegend: false, catAxisOrientation: "maxMin", barGapWidthPct: 40, ...chartBase,
  ...chartTitle("Bekor %, kategoriya bo'yicha; platforma 22,0%, hammasi tasodifiy oraliqda"),
});
s.addNotes("Tasodifiy oraliq: platforma o'rtachasi p va segmentdagi buyurtmalar soni n bo'lsa, p ± 2·√(p(1−p)/n). Maishiy texnika 28,2% eng yuqori, lekin oraliq 14,8–29,3% ichida. 4 ta kesimning birortasida ajralib turadigan segment yo'q: muammo platformaga xos.\nSavol: tasodifiy oraliq nima? Javob: kichik guruhda foiz tasodifan katta yoki kichik chiqadi; oraliq muammoni noto'g'ri belgilamaslik uchun, statistik test qilmadik.");

// ------------------------------------------------------------ 8. Topilma 2
s = pres.addSlide({ masterName: "MB_CONTENT", sectionTitle: "KPI va topilmalar" });
s.addText("Maishiy texnika tushumning 21% ini beradi, yo'qotishning 34% ini oladi", { placeholder: "title" });
const cats = ["Maishiy texnika", "Elektronika", "Poyabzal", "Kiyim", "Uy-ro'zg'or", "Go'zallik", "Bolalar uchun", "Sport"];
s.addChart(pres.charts.BAR, [
  { name: "Tushumdagi ulushi, %", labels: cats, values: [21.4, 42.3, 7.4, 6.5, 7.6, 5.3, 5.4, 4.0] },
  { name: "Yo'qotishdagi ulushi, %", labels: cats, values: [33.5, 21.3, 10.9, 9.7, 9.6, 5.9, 4.8, 4.2] },
], {
  x: 0.5, y: 1.45, w: 8.0, h: 5.35, barDir: "bar", barGrouping: "clustered", chartColors: [HEX.neutral, HEX.orange],
  dataLabelPosition: "outEnd", dataLabelFormatCode: "0.0", showLegend: true, legendPos: "t", legendFontSize: 13, legendColor: HEX.text,
  catAxisOrientation: "maxMin", barGapWidthPct: 30, ...chartBase,
});
num(s, "33,5%", { x: 9.0, y: 1.55, w: 3.8, h: 1.2, fontSize: 72, color: C.accent2 });
T(s, "maishiy texnikaning yo'qotishdagi ulushi: 79,1 mln so'm", { x: 9.0, y: 2.75, w: 3.6, h: 0.7, fontSize: 15, color: C.accent6 });
num(s, "21,4%", { x: 9.0, y: 3.5, w: 3.8, h: 0.8, fontSize: 36, color: C.accent1 });
T(s, "tushumdagi ulushi; bekor qilingan buyurtmaning o'rtacha cheki ~2,5 mln", { x: 9.0, y: 4.3, w: 3.6, h: 0.75, fontSize: 15, color: C.accent6 });
dotLine(s, 9.0, 5.45, 3.6, HEX.navy);
T(s, [{ text: "Toshkent: ", options: { bold: true, color: C.text2 } }, { text: "yo'qotishning 47,1%, chunki yakuniy buyurtmalarning 49,2% i shu yerda", options: { color: C.text1 } }], { x: 9.0, y: 5.65, w: 3.6, h: 0.9, fontSize: 15 });
s.addNotes("Maishiy texnika qimmat: har bir bekor ko'p pul olib ketadi (gipoteza). Toshkentda bekor % o'rtacha (22,4%), lekin hajm katta. Shuning uchun pilotni pul ko'p yo'qolayotgan joydan boshlash taklif qilinadi.\nSavol: nega sotuvchilarda bekor % yo'q? Javob: buyurtmalarning ~46% ida bir nechta sotuvchi bor, bekor qilishni bittasiga bog'lab bo'lmaydi.");

// ------------------------------------------------------------ 9. Tavsiyalar
pres.addSection({ title: "Tavsiyalar" });
s = pres.addSlide({ masterName: "MB_CONTENT", sectionTitle: "Tavsiyalar" });
s.addText("Uchta tavsiya: jarayon, pilot va sababni o'lchash", { placeholder: "title" });
// Asosiy tavsiya: katta to'q ko'k karta
s.addShape(pres.shapes.ROUNDED_RECTANGLE, { x: 0.6, y: 1.55, w: 6.5, h: 5.15, rectRadius: 0.06, fill: { color: C.text2 }, line: { type: "none" } });
num(s, "01", { x: 1.0, y: 1.85, w: 2, h: 0.7, fontSize: 32, color: C.accent4 });
num(s, "Umumiy jarayonga ishlash", { x: 1.0, y: 2.6, w: 5.8, h: 0.6, fontSize: 26, color: C.background1 });
T(s, "Bitta segmentni aybdor qilmasdan, buyurtmani tasdiqlash va yetkazish jarayonini yaxshilash.", { x: 1.0, y: 3.3, w: 5.6, h: 0.9, fontSize: 16, color: "E5ECF6" });
dotLine(s, 1.0, 4.55, 5.6, HEX.orangeL);
num(s, "+47,1 mln", { x: 1.0, y: 4.75, w: 5.6, h: 0.9, fontSize: 44, color: C.accent4 });
T(s, "what-if: yo'qotishning 20% i saqlansa; KPI 3 22,0% dan 17,6% ga tushadi. Ssenariy, kafolat emas.", { x: 1.0, y: 5.7, w: 5.6, h: 0.8, fontSize: 14, color: "E5ECF6" });
// Ikki kichik tavsiya
const small = [
  ["02", "Pilot: Toshkent, maishiy texnika", "Yetkazishdan oldin qo'ng'iroq bilan tasdiqlash.", "O'lchash: pilotdan oldin va keyin bekor % va yo'qotilgan summa."],
  ["03", "Bekor qilish sababini yig'ish", "Sabab kodi va to'lov turi majburiy, yetkazilgan sana yoziladi.", "1–2 oyda sabablar ko'rinadi, 1-tavsiya tekshiriladi."],
];
small.forEach(([n, head, body, m], i) => {
  const y = 1.55 + i * 2.65;
  s.addShape(pres.shapes.ROUNDED_RECTANGLE, { x: 7.4, y, w: 5.3, h: 2.5, rectRadius: 0.06, fill: { color: C.background2 }, line: { type: "none" } });
  num(s, n, { x: 7.7, y: y + 0.2, w: 1, h: 0.5, fontSize: 20, color: C.accent1 });
  num(s, head, { x: 8.5, y: y + 0.22, w: 4.0, h: 0.5, fontSize: 18, color: C.text2 });
  T(s, body, { x: 7.7, y: y + 0.85, w: 4.8, h: 0.7, fontSize: 15, color: C.text1 });
  T(s, m, { x: 7.7, y: y + 1.6, w: 4.8, h: 0.7, fontSize: 13, color: C.accent6 });
});
s.addNotes("Tavsiyalar topilmalardan chiqadi. Asosiysi birinchisi: muammo platformaga xos. What-if Power BI ning 5-sahifasidagi slayder bilan ko'rsatiladi: faraz, saqlangan buyurtma o'z summasi bilan yetkaziladi; bu ssenariy, kafolat emas. Sabab gipoteza: ma'lumotda bekor qilish sababi yo'q.");

// ------------------------------------------------------------ 10. Yakun (muqovaning aks-sadosi)
s = pres.addSlide({ masterName: "MB_COVER", sectionTitle: "Tavsiyalar" });
s.addText("Avval sababni o'lchash, keyin pul ko'p yo'qolayotgan joyda pilot", { placeholder: "title", fontSize: 38 });
T(s, [
  { text: "Keyingi qadam", options: { bold: true, color: C.accent4, breakLine: true } },
  { text: "1–2 oy: bekor qilish sabab kodini joriy qilish.", options: { color: C.background1, breakLine: true } },
  { text: "Keyin: Toshkent, maishiy texnika pilotini oldin va keyin o'lchash.", options: { color: C.background1 } },
], { x: 0.8, y: 4.75, w: 7.0, h: 1.5, fontSize: 17, paraSpaceAfter: 4 });
T(s, "Murodimov Javoxir  ·  Rahmat, savollarga tayyorman", { x: 0.8, y: 6.65, w: 7.0, h: 0.4, fontSize: 13, color: "AFC0DD" });
num(s, "Cheklovlar", { x: 9.0, y: 1.4, w: 3.8, h: 0.6, fontSize: 24, color: C.text2 });
const lim = ["Tannarx yo'q: foyda emas, tushum", "Bekor qilish sababi va yetkazilgan sana yo'q: sabab gipoteza", "10 oy, 1 200 buyurtma: prognoz va statistik test yo'q", "AI vizual, xarita, avtomatik xulosa ishlatilmadi"];
lim.forEach((l, i) => {
  const y = 2.3 + i * 1.05;
  dotLine(s, 9.0, y, 3.7, HEX.neutral);
  T(s, l, { x: 9.0, y: y + 0.15, w: 3.7, h: 0.8, fontSize: 15, color: C.text1 });
});
s.addNotes("Cheklovlarni o'zimiz aytamiz. Savol: nega xarita yo'q? Javob: hududlarning yarmida ma'lumot yo'q yoki 30 tadan kam buyurtma; buyurtmalarning yarmi Toshkentda, u xaritada eng kichik joy; ustunli grafik aniqroq. Savol: nega AI vizuallar yo'q? Javob: ular natijani qanday hisoblaganini tushuntira olmaymiz, ma'lumot ham ular uchun kichik.");

(async () => {
  const out = process.argv[2];
  await pres.writeFile({ fileName: out });
  await applyTheme(out, THEME);
  console.log("yozildi:", out);
})();
