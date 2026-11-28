// Kiểm các hàm thuần trong cad-dich.lsp mà không cần AutoCAD: cd:clean (lệnh DC),
// cd:han-only, cd:group, cd:scan-lines, cd:ent-text (lệnh DQ). Trình thông dịch AutoLISP tối giản ở lib/mini-lisp.mjs
// nạp đúng mã trong file .lsp và chạy.
// Phần gọi AutoCAD/Windows (ssget, tblnext, ADODB, htmlfile, WMI, startapp) KHÔNG được kiểm ở đây: phải thử trên AutoCAD thật.
// Dùng (từ gốc repo): node tools/cad-assistant/test-lsp.mjs
import { readFileSync } from "node:fs";
import { apply, bool, cons, entData, fns, fromArr, loadLisp, toArr } from "./lib/mini-lisp.mjs";

const SRC = readFileSync(new URL("./cad-dich.lsp", import.meta.url), "utf8");

// ---------- Kiểm ----------
let fails = 0;
const ok = (cond, msg) => { console.log(`${cond ? "ĐẠT " : "TRƯỢT"}  ${msg}`); if (!cond) fails++; };

ok(/^[\x00-\x7f]*$/.test(SRC), "cad-dich.lsp chỉ có ký tự ASCII");
let forms = [];
try { forms = loadLisp(SRC); ok(true, `ngoặc cân bằng, ${forms.length} biểu thức cấp ngoài`); }
catch (e) { ok(false, `cú pháp: ${e.message}`); }
const NEED = ["CD:CLEAN", "CD:HEX4", "CD:HEXVAL", "C:DC", "C:CADDICH", "CD:HAN-P", "CD:HAN-ONLY", "CD:GROUP", "CD:SCAN-LINES", "CD:ENT-TEXT", "CD:BLOCK-EDS", "C:DQ", "C:CADQUET"];
ok(NEED.every((n) => fns[n]), `có đủ hàm: ${NEED.filter((n) => !fns[n]).join(", ") || "đủ"}`);
const call = (name, vals) => apply(fns[name], vals);

// clean(s, mtext, uni, dbcs)
const clean = (s, mtext = true, uni = true, dbcs = false) => call("CD:CLEAN", [s, bool(mtext), bool(uni), bool(dbcs)]);
const show = (s) => JSON.stringify(s);
const CASES = [
  ["{\\fPMingLiU|b0|i0|c136|p34;鋁板厚度3mm}\\P{\\C1;氟碳烤漆}", true, true, "鋁板厚度3mm\r\n氟碳烤漆", "font PMingLiU, xuống dòng \\P, màu \\C1"],
  ["\\A1;\\H2.5x;\\W0.8;\\Q15;\\T1.1;不鏽鋼\\~髮絲紋", true, true, "不鏽鋼 髮絲紋", "\\A \\H \\W \\Q \\T, cách cứng \\~"],
  ["\\pxqc,i-3,l3;公差\\S+0.5^-0.5;mm", true, true, "公差+0.5/-0.5mm", "đoạn văn \\p, phân số xếp chồng \\S"],
  ["{\\c16711680;\\Lsilicone\\l} \\Ooverline\\o \\Kstrike\\k", true, true, "silicone overline strike", "màu RGB \\c, gạch chân/trên/ngang"],
  ["C:\\\\Temp \\{x\\}", true, true, "C:\\Temp {x}", "ký tự thật \\\\ \\{ \\}"],
  ["\\U+92C1\\U+677F", true, true, "鋁板", "\\U+XXXX → chữ (LISP Unicode)"],
  ["\\U+92C1\\U+677F", true, false, "\\U+92C1\\U+677F", "\\U+XXXX giữ nguyên khi LISP cũ"],
  ["\\M+2BBB2\\P", true, true, "\\M+2BBB2", "mã Big5 \\M+ giữ nguyên để ứng dụng giải mã"],
  ["%%c50 %%d %%p0.5 %%u鋁板%%u %%%", false, true, "Ø50 ° ±0.5 鋁板 %", "TEXT: %%c %%d %%p %%u %%%"],
  ["%%c50", false, false, "%%c50", "TEXT, LISP cũ: %%c giữ nguyên"],
  ["A\\B {x}", false, true, "A\\B {x}", "TEXT: dấu \\ và {} là chữ thật"],
  ["\\U+12", false, true, "\\U+12", "\\U+ thiếu chữ số hex: giữ nguyên"],
  ["  \\P\\P  ", true, true, "", "chỉ có mã và khoảng trắng → rỗng"],
];
for (const [inp, mtext, uni, want, label] of CASES) {
  const got = clean(inp, mtext, uni);
  ok(got === want, `${label}: ${show(inp)} → ${show(got)}`);
}

// LISP cũ trên Windows Big5: 許 = B3 5C, byte sau trùng mã dấu "\"
const XU = "\xb3\x5c";
ok(clean(XU + "\\P" + XU, true, false, true) === XU + "\r\n" + XU, "Big5 2 byte (許 = B3 5C) không bị cắt khi bật dbcs");

// Ca đối chứng: phép kiểm phải trượt khi kỳ vọng sai hoặc tắt xử lý
ok(clean(XU + "\\P", true, false, false) !== XU + "\r\n", "đối chứng: tắt dbcs thì 許 bị cắt hỏng (chứng tỏ ca Big5 có ý nghĩa)");
ok(clean(CASES[0][0], false, true) !== CASES[0][3], "đối chứng: coi MTEXT như TEXT thì mã định dạng còn nguyên");
ok(clean("\\U+92C1", true, true) !== "鋁板", "đối chứng: kỳ vọng sai phải trượt");

// ---------- Lệnh DQ ----------
const hanOnly = (s, dbcs = false) => call("CD:HAN-ONLY", [s, bool(dbcs)]);
const HAN = [
  ["牆底部高程+536.5", false, "牆底部高程", "bỏ cao độ +536.5 dính sau chữ"],
  ["cb9-2", false, "", "ký hiệu cb9-2 → rỗng"],
  ["+551.5", false, "", "số đo thuần → rỗng"],
  ["B1F 鋁板 3mm 厚", false, "鋁板 厚", "chữ Latin, số giữa 2 cụm → 1 dấu cách"],
  ["鋁板厚度3mm，氟碳烤漆\r\n不鏽鋼", false, "鋁板厚度 氟碳烤漆 不鏽鋼", "dấu phẩy toàn khổ và xuống dòng là chỗ ngắt"],
  ["\\M+2BE54\\M+2AA4F厚度3mm", false, "\\M+2BE54\\M+2AA4F厚度", "giữ mã Big5 \\M+2XXXX chưa giải"],
  ["\\U+92C1\\U+677F 3mm", false, "\\U+92C1\\U+677F", "giữ mã \\U+XXXX (LISP cũ)"],
  ["\\M+9ZZZZ\\U+12", false, "", "mã hỏng không giữ"],
  ["𠀋鋁", false, "𠀋鋁", "chữ Hán mở rộng B (mã > FFFF)"],
];
for (const [inp, dbcs, want, label] of HAN) {
  // Chạy như AutoCAD: chuỗi từ entget đi qua cd:clean trước
  const got = hanOnly(inp, dbcs);
  ok(got === want, `han-only ${label}: ${show(inp)} → ${show(got)}`);
}
ok(call("CD:HAN-P", [0xd840]) && call("CD:HAN-P", [0x92c1]) && !call("CD:HAN-P", [0xff0c]) && !call("CD:HAN-P", [0x41]),
  "han-p: nhận nửa surrogate D840 và 鋁, không nhận dấu phẩy toàn khổ và chữ A");
ok(hanOnly(XU + "+5" + XU, true) === XU + " " + XU, "han-only Big5 2 byte (dbcs): giữ cả 2 byte, số ở giữa → dấu cách");
ok(hanOnly(XU + "+5", false) !== XU, "đối chứng: tắt dbcs thì byte Big5 không được coi là chữ Hán");

// Chuỗi MTEXT thật: định dạng font + cao độ, đi qua cd:clean rồi cd:han-only
const pipe = (ed) => {
  const raw = call("CD:ENT-TEXT", [ed]);
  if (raw === null) return null;
  const typ = toArr(ed).find((p) => p.car === 0).cdr;
  return hanOnly(call("CD:CLEAN", [raw, bool(typ !== "TEXT"), bool(true), null]));
};
const EDS = [
  [entData([[0, "MTEXT"], [1, "{\\fPMingLiU|b0|i0|c136|p34;牆底部高程}+536.5\\P{\\C1;\\A1;cb9-2}"]]), "牆底部高程", "MTEXT có font, màu, \\A1, ký hiệu cb9-2"],
  [entData([[0, "TEXT"], [1, "牆底部高程+551.5"]]), "牆底部高程", "TEXT có cao độ khác vẫn ra cùng chuỗi"],
  [entData([[0, "MTEXT"], [3, "{\\fPMingLiU;帷幕牆"], [1, "直料}"]]), "帷幕牆直料", "MTEXT dài: ghép mã 3 + mã 1"],
  [entData([[0, "MULTILEADER"], [304, "{\\fPMingLiU;鋁板}厚3mm"]]), "鋁板厚", "MULTILEADER: chữ ở mã 304"],
  [entData([[0, "MULTILEADER"], [302, "x"]]), null, "MULTILEADER không có mã 304 → bỏ qua"],
  [entData([[0, "TEXT"], [1, "%%c50"]]), "", "TEXT chỉ có số → rỗng (DQ bỏ)"],
];
for (const [ed, want, label] of EDS) {
  const got = pipe(ed);
  ok(got === want, `DQ ${label}: ${show(got)}`);
}

const grp = call("CD:GROUP", [fromArr(["鋁板", "牆底部高程", "鋁板", "厚度", "牆底部高程", "鋁板"])]);
const grpArr = toArr(grp).map((p) => `${p.car}=${p.cdr}`).join(", ");
ok(grpArr === "鋁板=3, 牆底部高程=2, 厚度=1", `gom nhóm, đếm, xếp nhiều lần trước: ${grpArr}`);
const tie = toArr(call("CD:GROUP", [fromArr(["乙", "甲", "乙", "甲"])])).map((p) => p.car).join("");
ok(tie === "乙甲" && "乙" < "甲", `cùng số lần thì xếp theo mã chữ: ${tie}`);
ok(grpArr !== "鋁板=2, 牆底部高程=2, 厚度=1", "đối chứng: đếm sai phải trượt");

const lines = toArr(call("CD:SCAN-LINES", ["A棟.dwg", 7, grp]));
ok(lines.join("|") === "#CADSCAN\t1\tA棟.dwg\t7|3\t鋁板|2\t牆底部高程|1\t厚度", `dòng file quét: ${show(lines.join("|"))}`);

console.log(fails ? `\n${fails} phép kiểm TRƯỢT` : "\nTất cả phép kiểm đạt.");
process.exit(fails ? 1 : 0);
