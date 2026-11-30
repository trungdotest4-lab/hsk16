// Kiểm các file của ứng dụng trợ lý Windows trên máy dev (không chạy được PowerShell/WinForms ở đây):
//  - .ps1 phải là UTF-8 có BOM (Windows PowerShell 5.1 đọc file không BOM theo ANSI làm hỏng tiếng Việt)
//  - .bat chỉ ASCII, xuống dòng CRLF
//  - sinh app/test-vectors.json: bộ ca cho test-gia-lap.ps1, đáp án lấy từ lib/lookup.mjs và lib/scan.mjs (bản đã kiểm).
//    Bộ ca mang theo 1 từ điển thu nhỏ (mọi mục mà các ca cần) để phép kiểm trên Windows không đổi kết quả
//    khi người dùng đã thêm từ mới vào từ điển thật.
// Dùng (từ gốc repo): node --no-warnings tools/cad-assistant/test-app.mjs [--write]
//   không có --write: báo lỗi nếu test-vectors.json đã cũ so với từ điển
import { readFileSync, writeFileSync } from "node:fs";
import { loadDict, segment } from "./lib/lookup.mjs";
import { extractCandidates, parseScan, scanRuns } from "./lib/scan.mjs";
import { lispScanLines, scanFileContent, SAMPLE_DRAWING } from "./lib/sample-scan.mjs";
import { pinyinToZhuyin } from "./lib/zhuyin.mjs";

const here = (p) => new URL(p, import.meta.url);
let fails = 0;
const ok = (cond, msg) => { console.log(`${cond ? "ĐẠT " : "TRƯỢT"}  ${msg}`); if (!cond) fails++; };

// 1. Mã hóa file
for (const f of ["app/core.ps1", "app/cad-dich-app.ps1", "app/run-assistant.ps1", "app/selftest-ui.ps1", "app/test-them-tu.ps1", "app/lay-log.ps1", "app/test-gia-lap.ps1"]) {
  const b = readFileSync(here(f));
  const bom = b[0] === 0xef && b[1] === 0xbb && b[2] === 0xbf;
  const doubleBom = bom && b[3] === 0xef && b[4] === 0xbb && b[5] === 0xbf;
  let utf8 = true;
  try { new TextDecoder("utf-8", { fatal: true }).decode(b); } catch { utf8 = false; }
  ok(bom && !doubleBom && utf8, `${f}: UTF-8 có đúng 1 BOM`);
}
for (const f of ["start-assistant.bat", "test-gia-lap.bat", "test-them-tu.bat", "lay-log.bat"]) {
  const s = readFileSync(here(f), "latin1");
  ok(/^[\x00-\x7f]*$/.test(s) && !/[^\r]\n/.test(s), `${f}: ASCII, CRLF`);
}
// Đối chứng cho phép kiểm BOM: một chuỗi không BOM phải bị coi là thiếu
const noBom = Buffer.from("# x");
ok(!(noBom[0] === 0xef && noBom[1] === 0xbb), "đối chứng: file không BOM bị phát hiện");

// Vòng lặp lồng: trong lúc trợ lý chạy không được mở hộp modal (từng nghi làm trợ lý tắt khi thêm từ)
const modal = (s) => s.split("\n").filter((l) => !l.trim().startsWith("#") && /\.ShowDialog\(|\[Windows\.Forms\.Application\]::DoEvents/.test(l));
ok(modal(readFileSync(here("app/cad-dich-app.ps1"), "utf8")).length === 0, "app/cad-dich-app.ps1: không có ShowDialog, DoEvents");
ok(modal("# $x.ShowDialog()\n  [void]$dlg.ShowDialog($form)").length === 1, "đối chứng: phép kiểm bắt được ShowDialog, bỏ qua dòng chú thích");

// 2. Bộ ca cho PowerShell
const dict = loadDict();
const fmt = (d, segs) => segs.map((s) => (s.hit ? `${s.text}=${s.hit[0].vi}` : `[${s.text}]`)).join(" | ");
// Mã Big5 của 1 chữ: dò ngược bảng giải mã Big5 có sẵn trong Node
const big5 = new Map();
const dec = new TextDecoder("big5");
for (let hi = 0x81; hi <= 0xfe; hi++)
  for (const lo of [...Array(0x3f).keys()].map((k) => k + 0x40).concat([...Array(0x5e).keys()].map((k) => k + 0xa1))) {
    const ch = dec.decode(new Uint8Array([hi, lo]));
    if (ch.length === 1 && !big5.has(ch)) big5.set(ch, ((hi << 8) | lo).toString(16).toUpperCase());
  }
const mBig5 = (s) => [...s].map((c) => `\\M+2${big5.get(c)}`).join("");
const uEsc = (s) => [...s].map((c) => `\\U+${c.codePointAt(0).toString(16).toUpperCase().padStart(4, "0")}`).join("");
ok(big5.get("許") === "B35C", `bảng Big5 đúng: 許 = ${big5.get("許")} (cần B35C)`);

const NOTES = [
  "鋁板厚度3mm，氟碳烤漆",
  "鋁板厚度３ｍｍ，氟碳烤漆",
  "不鏽鋼髮絲紋，滿焊後研磨拋光",
  "帷幕牆直料與橫料間距1200，依現場丈量為準",
  "結構膠及耐候膠打膠前須清潔",
  "電腦",
];

// Lệnh DQ giả lập: file quét do chính mã LISP sinh ra
const scanContent = scanFileContent(lispScanLines());
const scan = parseScan(scanContent);
const IGNORE = ["及"]; // danh sách "Bỏ qua" so nguyên cụm
const fmtCand = (c) => `${c.text}|${c.count}|${c.context}`;

// Thêm từ mới vào từ điển trong bộ nhớ (Add-CadOverlay): ca 牆底部高程 → thêm 高程 thì tách ra 高程
const OVERLAY = { tc: "高程", pinyin: "gao1 cheng2", zhuyin: "", vi: "Cao độ (ca kiểm thử)", category: "ghi chú" };
const OVERLAY_NOTE = "牆底部高程+536.5";
const withWord = (d, w, e) => ({ ...d, map: new Map([...d.map, [w, [e]]]), maxLen: Math.max(d.maxLen, [...w].length) });
const dict2 = withWord(dict, OVERLAY.tc, { p: OVERLAY.pinyin, z: "", vi: OVERLAY.vi, cat: OVERLAY.category, src: "cad", user: true });

// Từ điển thu nhỏ: mọi chuỗi con (tới maxLen chữ) của các ca có trong từ điển thật
const texts = [...NOTES, ...scan.lines.map((l) => l.text), OVERLAY_NOTE];
const mini = {};
for (const t of texts) {
  const ch = [...t.normalize("NFKC").trim()];
  for (let i = 0; i < ch.length; i++)
    for (let n = 1; n <= dict.maxLen && i + n <= ch.length; n++) {
      const w = ch.slice(i, i + n).join("");
      if (dict.map.has(w)) mini[w] = dict.map.get(w);
    }
}

const vectors = {
  note: "Sinh tự động bởi test-app.mjs từ lib/lookup.mjs, lib/scan.mjs và cad-dich.lsp. Không sửa tay.",
  dictCount: dict.count,
  maxLen: dict.maxLen,
  hitWord: "鋁板",
  miniDict: mini,
  decode: [
    { label: "\\U+XXXX (LISP cũ)", input: uEsc("鋁板") + "厚度", expect: "鋁板厚度" },
    { label: "\\M+2XXXX (Big5)", input: mBig5("鋁板"), expect: "鋁板" },
    { label: "Big5 許 = B35C", input: "\\M+2B35C", expect: "許" },
    { label: "%%c %%d %%p", input: "%%c50 %%d %%p0.5", expect: "Ø50 ° ±0.5" },
    { label: "BOM và khoảng trắng", input: "\uFEFF  鋁板 \r\n", expect: "鋁板" },
    { label: "chữ thường giữ nguyên", input: "C:\\Temp", expect: "C:\\Temp" },
  ],
  segment: NOTES.map((n) => ({ input: n, expect: fmt(dict, segment(dict, n)) })),
  scan: {
    content: scanContent,
    drawing: SAMPLE_DRAWING,
    lines: scan.lines.map((l) => `${l.count}|${l.text}`),
    ignore: IGNORE,
    expect: extractCandidates(dict, scan.lines, new Set(IGNORE)).map(fmtCand),
  },
  overlay: {
    item: OVERLAY,
    note: OVERLAY_NOTE,
    before: fmt(dict, segment(dict, OVERLAY_NOTE)),
    after: fmt(dict2, segment(dict2, OVERLAY_NOTE)),
    runsBefore: scanRuns(dict, OVERLAY_NOTE).join(" | "),
    runsAfter: scanRuns(dict2, OVERLAY_NOTE).join(" | "),
  },
  // Ca cho add-terms.mjs chạy thật trên Windows (trên bản sao tạm của file dữ liệu)
  addTerms: {
    queue: [
      { tc: "高程", pinyin: "gao1 cheng2", zhuyin: "", vi: "Cao độ (ca kiểm thử)", category: "ghi chú", context: OVERLAY_NOTE },
      { tc: "牆底部", pinyin: "qiang2", zhuyin: "", vi: "ca kiểm thử pinyin thiếu âm tiết", category: "ghi chú", context: "" },
      { tc: "鋁板", pinyin: "", zhuyin: "", vi: "ca kiểm thử trùng thuật ngữ chuẩn", category: "vật liệu", context: "" },
    ],
    expectAdded: "高程",
    expectPinyin: "gāo chéng",
    expectZhuyin: pinyinToZhuyin("gāo chéng"),
    expectRejected: "牆底部",
    expectSkipped: "鋁板",
  },
  samples: [
    { label: "ghi chú tấm nhôm", text: "鋁板厚度3mm，氟碳烤漆" },
    { label: "ghi chú inox nhiều dòng", text: "不鏽鋼髮絲紋\r\n滿焊後研磨拋光" },
    { label: "ghi chú dạng \\U+XXXX (AutoLISP cũ)", text: uEsc("帷幕牆") + "直料間距1200" },
  ].map((s) => {
    const plain = s.text.replace(/\\U\+([0-9A-F]{4})/g, (_, h) => String.fromCharCode(parseInt(h, 16)));
    // Popup phải hiện các cụm có nghĩa này
    return { ...s, expect: segment(dict, plain).filter((x) => x.hit).map((x) => `${x.text} = ${x.hit[0].vi}`).join("; ") };
  }),
};

// Từ điển thu nhỏ phải cho đúng kết quả như từ điển thật (nếu không, phép kiểm trên Windows vô nghĩa)
const miniDict = { maxLen: dict.maxLen, map: new Map(Object.entries(mini)) };
ok(NOTES.every((n) => fmt(miniDict, segment(miniDict, n)) === fmt(dict, segment(dict, n))), `từ điển thu nhỏ (${Object.keys(mini).length} mục) tách giống từ điển thật`);
ok(JSON.stringify(extractCandidates(miniDict, scan.lines, new Set(IGNORE))) === JSON.stringify(extractCandidates(dict, scan.lines, new Set(IGNORE))), "từ điển thu nhỏ tìm từ mới giống từ điển thật");
const shrunk = { maxLen: dict.maxLen, map: new Map(Object.entries(mini).filter(([k]) => k !== "鋁板")) };
ok(fmt(shrunk, segment(shrunk, NOTES[0])) !== fmt(dict, segment(dict, NOTES[0])), "đối chứng: bỏ 鋁板 khỏi từ điển thu nhỏ thì kết quả phải khác");
ok(extractCandidates(dict, scan.lines).length === vectors.scan.expect.length + 1, "danh sách Bỏ qua có tác dụng (bớt đúng 1 cụm 及)");
ok(vectors.overlay.before !== vectors.overlay.after && vectors.overlay.runsAfter !== vectors.overlay.runsBefore, `ca thêm từ có tác dụng: "${vectors.overlay.runsBefore}" → "${vectors.overlay.runsAfter}"`);

const json = JSON.stringify(vectors, null, 2) + "\n";
const file = here("app/test-vectors.json");
if (process.argv.includes("--write")) {
  writeFileSync(file, json);
  console.log(`Đã ghi app/test-vectors.json: ${vectors.decode.length} ca giải mã, ${vectors.segment.length} ca tách, ${vectors.scan.expect.length} cụm từ mới, ${vectors.samples.length} mẫu giả lập.`);
} else {
  let cur = "";
  try { cur = readFileSync(file, "utf8"); } catch { /* chưa có */ }
  ok(cur === json, "app/test-vectors.json khớp với từ điển và mã hiện tại (nếu trượt: chạy lại với --write)");
}

console.log(fails ? `\n${fails} phép kiểm TRƯỢT` : "\nTất cả phép kiểm đạt.");
process.exit(fails ? 1 : 0);
