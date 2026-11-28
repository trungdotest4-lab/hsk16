// Chuẩn hóa pinyin người dùng gõ khi thêm từ mới trên máy Windows (bàn phím không gõ được dấu thanh).
// Nhận: "gao1 cheng2", "gao1cheng2", "lv3 ban3" (v = ü), "gāo chéng", "gāochéng", hoặc để trống.
import { parseSyllable, baseToZhuyin, splitJoined } from "./zhuyin.mjs";

const MARKS = { a: "āáǎà", e: "ēéěè", i: "īíǐì", o: "ōóǒò", u: "ūúǔù", "ü": "ǖǘǚǜ" };

/** Đặt dấu thanh lên âm tiết không dấu: a/e trước, rồi o trong "ou", còn lại nguyên âm cuối. tone 5 hoặc 0 = thanh nhẹ. */
export function markTone(base, tone) {
  const b = base.replace(/v/g, "ü");
  if (!(tone >= 1 && tone <= 4)) return b;
  let idx = b.search(/[ae]/);
  if (idx < 0) idx = b.indexOf("ou");
  if (idx < 0) for (let k = b.length - 1; k >= 0; k--) if ("iouü".includes(b[k])) { idx = k; break; }
  if (idx < 0) return b;
  return b.slice(0, idx) + MARKS[b[idx]][tone - 1] + b.slice(idx + 1);
}

const valid = (syl) => !!baseToZhuyin(parseSyllable(syl).base);

/**
 * input: chuỗi người dùng gõ; tc: chữ Hán; ref: mảng âm tiết pinyin-pro cho tc (null nếu máy không có pinyin-pro).
 * Trả { pinyin } (âm tiết cách nhau 1 dấu cách), kèm auto: true nếu lấy từ pinyin-pro;
 * hoặc { error } nếu không dùng được.
 */
export function normalizeUserPinyin(input, tc, ref = null) {
  const n = [...tc].length;
  const s = String(input ?? "").normalize("NFC").trim().toLowerCase().replace(/u:/g, "ü");
  if (!s) return ref && ref.length === n ? { pinyin: ref.join(" "), auto: true } : { pinyin: "" };
  if (/[^a-zü\u0300-\u036fāáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜ0-5\s'’-]/.test(s.normalize("NFC")))
    return { error: `pinyin "${input}" có ký tự lạ` };

  let syl;
  const digits = /[0-5]/.test(s);
  if (digits) {
    syl = (s.match(/[a-zü]+[0-5]?/g) ?? []).map((t) => {
      const m = /^([a-zü]+)([0-5]?)$/.exec(t);
      return markTone(m[1], m[2] ? Number(m[2]) : 5);
    });
  } else {
    syl = s.split(/[\s'’-]+/).filter(Boolean);
    if (syl.length !== n) syl = splitJoined(s, n) ?? syl;
    syl = syl.map((x) => x.replace(/v/g, "ü"));
  }
  if (syl.length !== n) return { error: `pinyin có ${syl.length} âm tiết nhưng "${tc}" có ${n} chữ` };
  const bad = syl.find((x) => !valid(x));
  if (bad) return { error: `âm tiết pinyin lạ "${bad}"` };

  // Gõ toàn chữ không dấu, không số: không biết thanh. Lấy thanh từ pinyin-pro nếu chữ cái khớp.
  if (!digits && syl.every((x) => parseSyllable(x).tone === 5)) {
    if (ref && ref.length === n && syl.every((x, k) => parseSyllable(x).base === parseSyllable(ref[k]).base))
      return { pinyin: ref.join(" "), auto: true };
    return { error: "pinyin thiếu thanh điệu: gõ số thanh sau mỗi âm tiết, ví dụ gao1 cheng2 (số 5 là thanh nhẹ)" };
  }
  return { pinyin: syl.join(" ") };
}
