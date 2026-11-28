// Kiểm các file của ứng dụng trợ lý Windows trên máy dev (không chạy được PowerShell/WinForms ở đây):
//  - .ps1 phải là UTF-8 có BOM (Windows PowerShell 5.1 đọc file không BOM theo ANSI làm hỏng tiếng Việt)
//  - .bat chỉ ASCII, xuống dòng CRLF
//  - sinh app/test-vectors.json: bộ ca cho test-gia-lap.ps1, đáp án lấy từ lib/lookup.mjs (bản đã kiểm)
// Dùng (từ gốc repo): node --no-warnings tools/cad-assistant/test-app.mjs [--write]
//   không có --write: báo lỗi nếu test-vectors.json đã cũ so với từ điển
import { readFileSync, writeFileSync } from "node:fs";
import { loadDict, segment } from "./lib/lookup.mjs";

const here = (p) => new URL(p, import.meta.url);
let fails = 0;
const ok = (cond, msg) => { console.log(`${cond ? "ĐẠT " : "TRƯỢT"}  ${msg}`); if (!cond) fails++; };

// 1. Mã hóa file
for (const f of ["app/core.ps1", "app/cad-dich-app.ps1", "app/test-gia-lap.ps1"]) {
  const b = readFileSync(here(f));
  const bom = b[0] === 0xef && b[1] === 0xbb && b[2] === 0xbf;
  let utf8 = true;
  try { new TextDecoder("utf-8", { fatal: true }).decode(b); } catch { utf8 = false; }
  ok(bom && utf8, `${f}: UTF-8 có BOM`);
}
for (const f of ["start-assistant.bat", "test-gia-lap.bat"]) {
  const s = readFileSync(here(f), "latin1");
  ok(/^[\x00-\x7f]*$/.test(s) && !/[^\r]\n/.test(s), `${f}: ASCII, CRLF`);
}
// Đối chứng cho phép kiểm BOM: một chuỗi không BOM phải bị coi là thiếu
const noBom = Buffer.from("# x");
ok(!(noBom[0] === 0xef && noBom[1] === 0xbb), "đối chứng: file không BOM bị phát hiện");

// 2. Bộ ca cho PowerShell
const dict = loadDict();
const fmt = (segs) => segs.map((s) => (s.hit ? `${s.text}=${s.hit[0].vi}` : `[${s.text}]`)).join(" | ");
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
const vectors = {
  note: "Sinh tự động bởi test-app.mjs từ lib/lookup.mjs. Không sửa tay.",
  dictCount: dict.count,
  hitWord: "鋁板",
  decode: [
    { label: "\\U+XXXX (LISP cũ)", input: uEsc("鋁板") + "厚度", expect: "鋁板厚度" },
    { label: "\\M+2XXXX (Big5)", input: mBig5("鋁板"), expect: "鋁板" },
    { label: "Big5 許 = B35C", input: "\\M+2B35C", expect: "許" },
    { label: "%%c %%d %%p", input: "%%c50 %%d %%p0.5", expect: "Ø50 ° ±0.5" },
    { label: "BOM và khoảng trắng", input: "\uFEFF  鋁板 \r\n", expect: "鋁板" },
    { label: "chữ thường giữ nguyên", input: "C:\\Temp", expect: "C:\\Temp" },
  ],
  segment: NOTES.map((n) => ({ input: n, expect: fmt(segment(dict, n)) })),
  samples: [
    { label: "ghi chú tấm nhôm", text: "鋁板厚度3mm，氟碳烤漆" },
    { label: "ghi chú inox nhiều dòng", text: "不鏽鋼髮絲紋\r\n滿焊後研磨拋光" },
    { label: "ghi chú dạng \\U+XXXX (AutoLISP cũ)", text: uEsc("帷幕牆") + "直料間距1200" },
  ].map((s) => {
    const plain = s.text.replace(/\\U\+([0-9A-F]{4})/g, (_, h) => String.fromCharCode(parseInt(h, 16)));
    // Popup ph\u1ea3i hi\u1ec7n c\u00e1c c\u1ee5m c\u00f3 ngh\u0129a n\u00e0y
    return { ...s, expect: segment(dict, plain).filter((x) => x.hit).map((x) => `${x.text} = ${x.hit[0].vi}`).join("; ") };
  }),
};
const json = JSON.stringify(vectors, null, 2) + "\n";
const file = here("app/test-vectors.json");
if (process.argv.includes("--write")) {
  writeFileSync(file, json);
  console.log(`Đã ghi app/test-vectors.json: ${vectors.decode.length} ca giải mã, ${vectors.segment.length} ca tách, ${vectors.samples.length} mẫu giả lập.`);
} else {
  let cur = "";
  try { cur = readFileSync(file, "utf8"); } catch { /* chưa có */ }
  ok(cur === json, "app/test-vectors.json khớp với từ điển hiện tại (nếu trượt: chạy lại với --write)");
}

console.log(fails ? `\n${fails} phép kiểm TRƯỢT` : "\nTất cả phép kiểm đạt.");
process.exit(fails ? 1 : 0);
