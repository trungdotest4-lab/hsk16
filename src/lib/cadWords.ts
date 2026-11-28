// Từ vựng phồn thể chuyên ngành CAD do trợ lý dịch trên máy tính lưu (tools/cad-assistant,
// file data/saved-cad-words.json). Người học nhập file đó vào đây để nghe phát âm và ôn flashcard.
// Danh sách từ chỉ nằm trong localStorage của máy; tiến độ ôn dùng chung lib/srs.ts với khóa "cad:<chữ>".
// File này không import gì để chạy kiểm được bằng Node (tools/cad-assistant/test-import.mjs).

export type CadWord = {
  tc: string; // chữ phồn thể
  pinyin: string;
  zhuyin: string;
  vi: string;
  category: string;
  check: boolean; // từ chưa được thẩm định
  context: string; // ghi chú bản vẽ chứa từ này
  savedAt: string;
};

export const CAD_WORDS_KEY = "cad-words";
export const cadKey = (w: CadWord) => `cad:${w.tc}`;

const str = (v: unknown, max: number) => (typeof v === "string" ? v.trim().slice(0, max) : "");

/** Kiểm 1 mục trong file; trả null nếu không dùng được. */
export function toCadWord(raw: unknown): CadWord | null {
  if (!raw || typeof raw !== "object") return null;
  const r = raw as Record<string, unknown>;
  const tc = str(r.tc, 20);
  const vi = str(r.vi, 300);
  if (!/^\p{Script=Han}{1,12}$/u.test(tc) || !vi) return null;
  return {
    tc,
    pinyin: str(r.pinyin, 80),
    zhuyin: str(r.zhuyin, 80),
    vi,
    category: str(r.category, 40),
    check: r.check === true,
    context: str(r.context, 200),
    savedAt: str(r.savedAt, 40),
  };
}

/**
 * Đọc nội dung file saved-cad-words.json. Chấp nhận { words: [...] }, mảng trần,
 * và "words" là 1 object đơn (PowerShell 5.1 đôi khi bỏ mảng 1 phần tử).
 */
export function parseCadWordsFile(text: string): { words: CadWord[]; bad: number } {
  let data: unknown;
  try {
    data = JSON.parse(text.replace(/^﻿/, ""));
  } catch {
    throw new Error("File không phải JSON hợp lệ.");
  }
  let list: unknown[];
  if (Array.isArray(data)) list = data;
  else if (data && typeof data === "object" && "words" in data) {
    const w = (data as { words: unknown }).words;
    list = Array.isArray(w) ? w : w ? [w] : [];
  } else throw new Error("File không có danh sách từ (cần trường \"words\").");
  const words: CadWord[] = [];
  let bad = 0;
  for (const raw of list) {
    const w = toCadWord(raw);
    if (w) words.push(w);
    else bad++;
  }
  return { words, bad };
}

/** Gộp từ mới vào danh sách cũ theo chữ phồn thể: từ đã có thì cập nhật nghĩa, giữ thứ tự cũ. */
export function mergeCadWords(cur: CadWord[], incoming: CadWord[]) {
  const out = [...cur];
  const idx = new Map(out.map((w, i) => [w.tc, i]));
  let added = 0;
  let updated = 0;
  let same = 0;
  for (const w of incoming) {
    const i = idx.get(w.tc);
    if (i === undefined) {
      idx.set(w.tc, out.length);
      out.push(w);
      added++;
    } else if (JSON.stringify(out[i]) !== JSON.stringify(w)) {
      out[i] = w;
      updated++;
    } else same++;
  }
  return { list: out, added, updated, same };
}

export function loadCadWords(): CadWord[] {
  if (typeof window === "undefined") return [];
  try {
    const raw = JSON.parse(localStorage.getItem(CAD_WORDS_KEY) ?? "[]");
    return Array.isArray(raw) ? raw.map(toCadWord).filter((w): w is CadWord => w !== null) : [];
  } catch {
    return [];
  }
}

export function saveCadWords(list: CadWord[]) {
  try {
    localStorage.setItem(CAD_WORDS_KEY, JSON.stringify(list));
  } catch {}
}
