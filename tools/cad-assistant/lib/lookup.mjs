// Tra cứu từ điển offline dict-tc-offline.json. Dùng chung cho script test và (bước sau) cầu nối AutoLISP.
import { readFileSync } from "node:fs";

export const DICT_PATH = new URL("../data/dict-tc-offline.json", import.meta.url);

export function loadDict(path = DICT_PATH) {
  const d = JSON.parse(readFileSync(path, "utf8"));
  return { ...d, map: new Map(Object.entries(d.entries)) };
}

// NFKC: đổi chữ/số toàn khoảng (３ｍｍ, ：) và ký tự bộ thủ Kangxi (U+2F00…) về dạng thường
const norm = (s) => s.normalize("NFKC").trim();

/** Tra đúng 1 từ. Trả mảng nghĩa (thuật ngữ CAD đứng trước) hoặc null nếu không có. */
export function lookup(dict, word) {
  return dict.map.get(norm(word)) ?? null;
}

const isHan = (ch) => /\p{Script=Han}/u.test(ch);

/**
 * Tách 1 dòng ghi chú bản vẽ theo khớp dài nhất từ trái sang phải.
 * Trả [{ text, hit }]: hit là mảng nghĩa, hoặc null với chữ Hán không có trong từ điển
 * và với đoạn không phải chữ Hán (số, chữ Latin, dấu câu).
 */
export function segment(dict, text) {
  const chars = [...norm(text)];
  const out = [];
  let i = 0;
  while (i < chars.length) {
    if (!isHan(chars[i])) {
      let j = i;
      while (j < chars.length && !isHan(chars[j])) j++;
      out.push({ text: chars.slice(i, j).join(""), hit: null });
      i = j;
      continue;
    }
    let len = Math.min(dict.maxLen, chars.length - i);
    for (; len > 0; len--) {
      const w = chars.slice(i, i + len).join("");
      const hit = dict.map.get(w);
      if (hit) { out.push({ text: w, hit }); break; }
    }
    if (len === 0) { out.push({ text: chars[i], hit: null }); len = 1; }
    i += len;
  }
  return out;
}
