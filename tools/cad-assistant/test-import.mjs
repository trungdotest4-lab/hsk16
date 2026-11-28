// Kiểm phần nhập file saved-cad-words.json của web app (src/lib/cadWords.ts).
// Dùng (từ gốc repo): node --no-warnings tools/cad-assistant/test-import.mjs
// Node 23+ tự bỏ kiểu TypeScript khi import file .ts.
import { parseCadWordsFile, mergeCadWords, toCadWord, cadKey } from "../../src/lib/cadWords.ts";

let fails = 0;
const ok = (cond, msg) => { console.log(`${cond ? "ĐẠT " : "TRƯỢT"}  ${msg}`); if (!cond) fails++; };
const throws = (fn) => { try { fn(); return false; } catch { return true; } };

const w1 = { tc: "鋁板", pinyin: "lǚ bǎn", zhuyin: "ㄌㄩˇ ㄅㄢˇ", vi: "Tấm nhôm, nhôm tấm", category: "vật liệu", source: "cad", check: false, context: "鋁板厚度3mm", savedAt: "2026-11-28T10:00:00" };
const w2 = { tc: "玻璃", pinyin: "bō li", zhuyin: "ㄅㄛ ˙ㄌㄧ", vi: "Kính", category: "vật liệu", source: "cad", check: true, context: "", savedAt: "" };

// Định dạng chuẩn do trợ lý ghi, có BOM
const file = "﻿" + JSON.stringify({ format: "hsk16-cad-words", version: 1, words: [w1, w2] });
let r = parseCadWordsFile(file);
ok(r.words.length === 2 && r.bad === 0 && r.words[0].zhuyin === w1.zhuyin && r.words[1].check === true, "đọc file chuẩn có BOM: 2 từ, giữ zhuyin và cờ chưa thẩm định");
// PowerShell 5.1 có thể ghi mảng 1 phần tử thành object đơn
r = parseCadWordsFile(JSON.stringify({ format: "hsk16-cad-words", words: w1 }));
ok(r.words.length === 1 && r.words[0].tc === "鋁板", "words là object đơn (PowerShell 5.1) vẫn đọc được");
ok(parseCadWordsFile(JSON.stringify([w1])).words.length === 1, "mảng trần đọc được");
// Mục hỏng bị bỏ, không làm hỏng cả file
r = parseCadWordsFile(JSON.stringify({ words: [w1, { tc: "abc", vi: "x" }, { tc: "鋁板厚度3mm", vi: "x" }, { tc: "鋁" }, null, 5] }));
ok(r.words.length === 1 && r.bad === 5, `bỏ 5 mục hỏng (không phải chữ Hán, lẫn số, thiếu nghĩa, null, số): còn ${r.words.length}, bỏ ${r.bad}`);
ok(throws(() => parseCadWordsFile("{không phải json")), "file không phải JSON báo lỗi");
ok(throws(() => parseCadWordsFile('{"a":1}')), "JSON không có words báo lỗi");

// Gộp: không trùng, cập nhật nghĩa
const a = parseCadWordsFile(JSON.stringify([w1])).words;
const b = parseCadWordsFile(JSON.stringify([{ ...w1, vi: "Tấm nhôm" }, w2])).words;
const m = mergeCadWords(a, b);
ok(m.list.length === 2 && m.added === 1 && m.updated === 1 && m.list[0].vi === "Tấm nhôm", "gộp: 1 từ mới, 1 từ cập nhật nghĩa, không nhân đôi");
const m2 = mergeCadWords(m.list, m.list);
ok(m2.list.length === 2 && m2.same === 2 && m2.added === 0, "nhập lại cùng file: không thêm gì");
ok(cadKey(m.list[0]) === "cad:鋁板", "khóa tiến độ ôn: cad:鋁板 (không đụng khóa HSK/bộ thủ)");

// Đối chứng
ok(toCadWord({ tc: "铝板x", vi: "x" }) === null, "đối chứng: chữ lẫn ký tự Latin bị loại");
ok(mergeCadWords(a, a).added !== 1, "đối chứng: kỳ vọng sai (thêm trùng) phải trượt");

console.log(fails ? `\n${fails} phép kiểm TRƯỢT` : "\nTất cả phép kiểm đạt.");
process.exit(fails ? 1 : 0);
