// Tìm cụm chữ Hán chưa có nghĩa trong file quét bản vẽ (lệnh DQ ghi ra %TEMP%\cad_scan_new.txt).
// Bản gốc để kiểm; app/core.ps1 (Read-CadScan, Get-CadScanRuns, Get-CadScanCandidates) làm y hệt
// và được so bằng app/test-vectors.json.
//
// Định dạng file quét (UTF-8, dòng CRLF):
//   #CADSCAN<TAB>1<TAB><tên bản vẽ><TAB><số đối tượng chữ đã quét>
//   <số lần><TAB><chuỗi chỉ còn chữ Hán, các đoạn số đo/ký hiệu đã thay bằng 1 dấu cách>
import { segment } from "./lookup.mjs";

const isHan = (ch) => /\p{Script=Han}/u.test(ch);
const CODEPAGES = { 1: "shift_jis", 2: "big5", 3: "euc-kr", 5: "gbk" }; // 4 (Johab) TextDecoder không có

/** Giống ConvertFrom-CadEscapes trong core.ps1: \U+XXXX, \M+NXXXX, %%c %%d %%p %%u %%o %%%. */
export function decodeEscapes(text) {
  if (!text) return "";
  let t = text.replace(/^﻿+/, "");
  t = t.replace(/\\U\+([0-9A-Fa-f]{4})/g, (_, h) => String.fromCharCode(parseInt(h, 16)));
  t = t.replace(/\\M\+([1-5])([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})/g, (m, cp, a, b) =>
    CODEPAGES[cp] ? new TextDecoder(CODEPAGES[cp]).decode(new Uint8Array([parseInt(a, 16), parseInt(b, 16)])) : m);
  t = t.replace(/%%[uUoO]/g, "").replace(/%%[cC]/g, "Ø").replace(/%%[dD]/g, "°").replace(/%%[pP]/g, "±");
  t = t.replace(/%%%/g, "%");
  return t.trim();
}

/** Đọc nội dung file quét. Trả { drawing, objects, lines: [{ count, text }] } (chỉ dòng có chữ Hán). */
export function parseScan(content) {
  const out = { drawing: "", objects: 0, lines: [] };
  for (const raw of content.replace(/^﻿/, "").split(/\r?\n/)) {
    if (raw.startsWith("#CADSCAN\t")) {
      const f = raw.split("\t");
      out.drawing = f[2] ?? "";
      out.objects = Number(f[3]) || 0;
      continue;
    }
    const m = /^(\d+)\t(.*)$/.exec(raw);
    if (!m) continue;
    const text = decodeEscapes(m[2]);
    if ([...text].some(isHan)) out.lines.push({ count: Number(m[1]), text });
  }
  return out;
}

/**
 * Các đoạn chữ Hán chưa được từ điển "phủ" trong 1 chuỗi. Được phủ = khớp 1 mục dài từ 2 chữ trở lên,
 * hoặc 1 thuật ngữ CAD. Chữ đơn chỉ khớp bộ thủ (như 高 trong 牆底部高程) vẫn tính là chưa phủ,
 * vì nó thường là một phần của thuật ngữ chưa có (高程). Chữ chưa phủ đứng liền nhau gộp thành 1 cụm.
 */
export function scanRuns(dict, text) {
  const runs = [];
  let cur = "";
  for (const seg of segment(dict, text)) {
    const han = isHan(seg.text[0]);
    const covered = han && seg.hit && (seg.text.length >= 2 || seg.hit.some((h) => h.src === "cad"));
    if (han && !covered) { cur += seg.text; continue; }
    if (cur) { runs.push(cur); cur = ""; }
  }
  if (cur) runs.push(cur);
  return runs;
}

/** Gom cụm chưa có nghĩa của cả bản vẽ, đếm số lần (nhân với số lần chuỗi xuất hiện), xếp nhiều lần trước. */
export function extractCandidates(dict, lines, ignore = new Set()) {
  const map = new Map();
  for (const ln of lines) {
    for (const r of scanRuns(dict, ln.text)) {
      if (ignore.has(r)) continue;
      const c = map.get(r);
      if (c) c.count += ln.count;
      else map.set(r, { text: r, count: ln.count, context: ln.text.slice(0, 40) });
    }
  }
  return [...map.values()].sort((a, b) =>
    b.count - a.count || b.text.length - a.text.length || (a.text < b.text ? -1 : a.text > b.text ? 1 : 0));
}
