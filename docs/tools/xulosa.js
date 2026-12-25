// MarketDB: xulosa va tavsiyalar (upgrade TZ, 1 va 11-bo'lim). Raqamlar SQL va Power BI dan tekshirilgan.
const fs = require("fs");
const {
  Document, Packer, Paragraph, TextRun, Table, TableRow, TableCell, WidthType, ShadingType,
  AlignmentType, BorderStyle, LevelFormat,
} = require("docx");

const NAVY = "1F3864", ORANGE = "B45309", MUTED = "6B7280", LINE = "D1D5DB";
const FONT = "Arial";
const W = 9638; // A4, 2 sm chetlar: 11906 - 2*1134

const r = (text, o = {}) => new TextRun({ text, font: FONT, size: o.size || 21, bold: o.bold, color: o.color, italics: o.italics });
const p = (runs, o = {}) => new Paragraph({ children: Array.isArray(runs) ? runs : [runs], spacing: { before: o.before || 0, after: o.after ?? 80, line: 264 }, ...o.extra });
const h = (text) => new Paragraph({
  children: [r(text, { size: 24, bold: true, color: NAVY })], spacing: { before: 200, after: 80 }, keepNext: true,
  border: { bottom: { style: BorderStyle.SINGLE, size: 6, color: LINE, space: 2 } },
});
const label = (l, text) => p([r(l + " ", { bold: true, color: NAVY }), r(text)], { after: 40 });
const bullet = (runs) => new Paragraph({ children: Array.isArray(runs) ? runs : [r(runs)], numbering: { reference: "b", level: 0 }, spacing: { after: 40, line: 264 } });

const border = { style: BorderStyle.SINGLE, size: 4, color: LINE };
const borders = { top: border, bottom: border, left: border, right: border };
function kpiTable(items) {
  const cw = Math.floor(W / items.length);
  const cell = (children, shade) => new TableCell({
    width: { size: cw, type: WidthType.DXA }, borders, children,
    shading: shade ? { type: ShadingType.CLEAR, fill: shade, color: "auto" } : undefined,
    margins: { top: 60, bottom: 60, left: 80, right: 80 },
  });
  return new Table({
    width: { size: cw * items.length, type: WidthType.DXA }, columnWidths: items.map(() => cw),
    rows: [
      new TableRow({ children: items.map(([v]) => cell([new Paragraph({ alignment: AlignmentType.CENTER, children: [r(v, { size: 26, bold: true, color: NAVY })] })], "F5F6F8")) }),
      new TableRow({ children: items.map(([, l]) => cell([new Paragraph({ alignment: AlignmentType.CENTER, children: [r(l, { size: 17, color: MUTED })] })])) }),
    ],
  });
}

function finding(title, parts) {
  return [
    new Paragraph({ children: [r(title, { size: 22, bold: true, color: ORANGE })], spacing: { before: 120, after: 40 }, keepNext: true }),
    ...parts.map(([l, t]) => label(l, t)),
  ];
}

const doc = new Document({
  creator: "Javoxir Murodimov", lastModifiedBy: "Javoxir Murodimov",
  styles: { default: { document: { run: { font: FONT, size: 21 } } } },
  numbering: { config: [{ reference: "b", levels: [{ level: 0, format: LevelFormat.BULLET, text: "•", alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 360, hanging: 240 } } } }] }] },
  sections: [{
    properties: { page: { size: { width: 11906, height: 16838 }, margin: { top: 1020, bottom: 1020, left: 1134, right: 1134 } } },
    children: [
      p(r("MarketDB: xulosa va tavsiyalar", { size: 32, bold: true, color: NAVY }), { after: 40 }),
      p(r("Murodimov Javoxir  ·  2026-12-11  ·  Ma'lumot: 2026-yil yanvar–oktyabr, 1 200 buyurtma, 320 mijoz, 65 mahsulot, 12 sotuvchi", { size: 18, color: MUTED }), { after: 120 }),

      h("1. Asosiy ko'rsatkichlar"),
      kpiTable([
        ["960 020 900", "Sof tushum, so'm (KPI 1)"],
        ["1 037 860", "O'rtacha chek, AOV (KPI 2)"],
        ["420 000", "Mediana chek"],
        ["22,01%", "Bekor va qaytarish (KPI 3)"],
        ["235 703 550", "Yo'qotilgan summa (19,7%)"],
      ]),
      p([r("Oddiy buyurtma (mediana) o'rtacha chekdan 2,5 baravar kichik: 5 mln so'mdan qimmat 34 ta buyurtma (3,7%) tushumning 34,4% ini beradi. Shuning uchun AOV yonida mediana ham ko'rsatiladi.")], { before: 100 }),

      h("2. Topilmalar va tavsiyalar"),
      ...finding("Topilma 1. Yo'qotish katta, lekin bitta joyga xos emas", [
        ["Topilma.", "Bekor qilingan va qaytarilgan buyurtmalardan 235,7 mln so'm yo'qolgan (mumkin bo'lgan tushumning 19,7%). 4 ta kesimdagi 24 segmentdan 23 tasi tasodifiy oraliqda, 1 tasida (\"Noma'lum\" to'lov turi, 17 buyurtma) ma'lumot kam; ajralib turadigan segment yo'q."],
        ["Sabab (gipoteza).", "Muammo bitta to'lov turi, shahar yoki kategoriyada emas, umumiy jarayonda (tasdiqlash, yetkazish, mahsulot tavsifi). Ma'lumotda sabab yo'q, tekshirib bo'lmaydi."],
        ["Tavsiya.", "Bitta segmentni \"aybdor\" qilmasdan, butun platforma jarayonini yaxshilash."],
        ["Kutilgan ta'sir.", "Yo'qotishning 20% i saqlansa: +47,1 mln so'm, KPI 3 22,0% dan 17,6% ga tushadi (faraz: saqlangan buyurtma o'z summasi bilan yetkaziladi; ssenariy, kafolat emas)."],
        ["O'lchash.", "KPI 3 oylar bo'yicha (Power BI, 4-sahifa)."],
      ]),
      ...finding("Topilma 2. Pul eng ko'p yo'qolayotgan joydan boshlash", [
        ["Topilma.", "Toshkent yo'qotishning 47,1% i (111,1 mln), chunki yakuniy buyurtmalarning 49,2% i shu yerda; bekor % o'rtacha (22,4%). Maishiy texnika tushumning 21,4% ini, lekin yo'qotishning 33,5% ini (79,1 mln) beradi; bekor % eng yuqori (28,2%), ammo tasodifiy oraliq ichida (14,8–29,3%)."],
        ["Sabab (gipoteza).", "Maishiy texnika qimmat: bekor qilingan buyurtmaning o'rtacha cheki ~2,5 mln so'm, har bir bekor ko'p pul olib ketadi."],
        ["Tavsiya.", "Pilot: Toshkentda maishiy texnika buyurtmasini yetkazishdan oldin qo'ng'iroq bilan tasdiqlash."],
        ["Kutilgan ta'sir.", "Aniq son va'da qilinmaydi: pilotdan oldin va keyin solishtiriladi."],
        ["O'lchash.", "5-sahifa, \"Kategoriya\" kesimi: maishiy texnika bekor % va yo'qotilgan summa, pilotdan oldin va keyin."],
      ]),
      ...finding("Topilma 3. Sababni bilish uchun ma'lumot yetishmaydi", [
        ["Topilma.", "Ma'lumotda bekor qilish sababi va yetkazilgan sana yo'q; 17 buyurtmada to'lov turi bo'sh. \"Nega bekor qilishyapti?\" savoliga hozir javob berib bo'lmaydi."],
        ["Tavsiya.", "Bekor va qaytarishda sabab kodini majburiy qilish (ro'yxatdan: narx, kechikish, mahsulot mos kelmadi, fikridan qaytdi…), yetkazilgan sanani yozish, to'lov turini majburiy maydon qilish."],
        ["Kutilgan ta'sir.", "1–2 oyda sabablar bo'yicha taqsimot paydo bo'ladi va 1-topilmadagi gipoteza tekshiriladi."],
        ["O'lchash.", "Sababi yozilgan bekor buyurtmalar ulushi (maqsad: ~100%), \"Noma'lum\" to'lov turi (maqsad: 0)."],
      ]),

      h("3. Boshqa kuzatuvlar"),
      bullet("Buyurtmalar yanvarda 81 ta, sentyabrda 165 ta: o'sish ikki baravar. Oktyabrda 14 ta buyurtma hali Processing."),
      bullet("Top 20% xaridor tushumning 67,2% ini beradi; qayta xarid qilganlar 77,7%; 320 mijozdan 60 tasi hech qachon buyurtma bermagan."),
      bullet("Elektronika va maishiy texnika tushumning 63,7% i; 34 ta mahsulot (A guruh) tushumning 79,6% ini beradi."),
      bullet("Chegirmalarga 66,8 mln so'm ketgan (chegirmagacha summaning 6,5%). Bekor % chegirma darajasiga qarab deyarli o'zgarmaydi (21–24%). Bu kuzatuv, sabab-oqibat emas."),

      h("4. Cheklovlar"),
      bullet("Tannarx va komissiya yo'q: foyda emas, faqat tushum hisoblandi."),
      bullet("Bekor qilish sababi va yetkazilgan sana yo'q: sabablar faqat gipoteza."),
      bullet("Ma'lumot 10 oylik va kichik (1 200 buyurtma): mavsumiylik va prognoz yo'q; segmentlar farqi tasodifiy oraliq bilan tekshirildi, statistik test qilinmadi."),
      bullet("Xaridorlarning ko'pi 2026-yildan oldin ro'yxatdan o'tgan: kohorta va \"yangi mijoz\" tahlili qilinmadi."),

      h("5. Raqamlar qanday tekshirildi"),
      p([r("Asl jadvallar o'zgartirilmagan, tozalash SQL VIEW larida. 76 ta avtomatik tekshiruv PASS (qatorlar soni, Ilova B dagi xatolar soni, yetim yozuvlar, oy, kategoriya, sotuvchi va shahar yig'indilari KPI 1 ga teng). Uchala KPI SQL va Power BI (DAX) da bir xil: 3/3 PASS. Hujjatdagi har bir raqam SQL yoki Power BI natijasidan olingan.")]),
    ],
  }],
});

Packer.toBuffer(doc).then((buf) => {
  const out = process.argv[2];
  fs.writeFileSync(out, buf);
  console.log("yozildi:", out);
});
