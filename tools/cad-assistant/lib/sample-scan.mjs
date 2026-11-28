// Bản vẽ giả lập để kiểm luồng lệnh DQ trên máy không có AutoCAD: danh sách đối tượng chữ (như entget trả về)
// được chạy qua đúng mã cad-dich.lsp (cd:ent-text → cd:clean → cd:han-only → cd:group → cd:scan-lines)
// bằng trình thông dịch lib/mini-lisp.mjs. Dùng chung cho test-flow.mjs và test-app.mjs.
import { readFileSync } from "node:fs";
import { apply, bool, entData, fns, fromArr, loadLisp, toArr } from "./mini-lisp.mjs";

loadLisp(readFileSync(new URL("../cad-dich.lsp", import.meta.url), "utf8"));

// Chuỗi thật hay gặp: cao độ dính sau chữ, mã định dạng MTEXT, ký hiệu chi tiết, chữ Big5 dạng \M+ (bản vẽ cũ)
export const SAMPLE_DRAWING = "A棟立面圖.dwg";
export const SAMPLE_EDS = [
  [[0, "MTEXT"], [1, "{\\fPMingLiU|b0|i0|c136|p34;牆底部高程}+536.5\\P{\\C1;\\A1;cb9-2}"]],
  [[0, "TEXT"], [1, "牆底部高程+551.5"]],
  [[0, "TEXT"], [1, "牆底部高程+413"]],
  [[0, "TEXT"], [1, "cb9-2"]],
  [[0, "TEXT"], [1, "+551.5"]],
  [[0, "MTEXT"], [1, "鋁板厚度3mm，氟碳烤漆\\P結構膠及耐候膠打膠前須清潔"]],
  [[0, "MULTILEADER"], [304, "{\\fPMingLiU;帷幕牆直料與橫料間距1200}"]],
  [[0, "MTEXT"], [1, "\\M+2BE54\\M+2AA4F厚3mm"]],
];

/** Chạy mã LISP của lệnh DQ trên danh sách đối tượng. Trả các dòng file quét (chưa ghép CRLF). */
export function lispScanLines(eds = SAMPLE_EDS, drawing = SAMPLE_DRAWING, { uni = true, dbcs = false } = {}) {
  const strs = [];
  for (const pairs of eds) {
    const ed = entData(pairs);
    const raw = apply(fns["CD:ENT-TEXT"], [ed]);
    if (raw === null) continue;
    const typ = pairs.find(([k]) => k === 0)[1];
    const clean = apply(fns["CD:CLEAN"], [raw, bool(typ !== "TEXT"), bool(uni), bool(dbcs)]);
    const s = apply(fns["CD:HAN-ONLY"], [clean, bool(dbcs)]);
    if (s !== "") strs.unshift(s); // c:DQ dùng cons nên danh sách ngược thứ tự; cd:group xếp lại nên không ảnh hưởng
  }
  const grp = apply(fns["CD:GROUP"], [fromArr(strs)]);
  return toArr(apply(fns["CD:SCAN-LINES"], [drawing, eds.length, grp]));
}

/** Nội dung file như ADODB.Stream ghi: UTF-8 có BOM, mỗi dòng kết thúc CRLF. */
export const scanFileContent = (lines) => "﻿" + lines.map((l) => l + "\r\n").join("");
