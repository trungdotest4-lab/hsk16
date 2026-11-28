// Chuyển pinyin có dấu thanh sang zhuyin (注音) theo cách viết của src/data/bothu.json:
// mỗi âm tiết cách nhau 1 dấu cách, dấu thanh đặt sau, thanh nhẹ "˙" đặt đầu âm tiết.

const INITIALS = {
  b: "ㄅ", p: "ㄆ", m: "ㄇ", f: "ㄈ", d: "ㄉ", t: "ㄊ", n: "ㄋ", l: "ㄌ",
  g: "ㄍ", k: "ㄎ", h: "ㄏ", j: "ㄐ", q: "ㄑ", x: "ㄒ",
  zh: "ㄓ", ch: "ㄔ", sh: "ㄕ", r: "ㄖ", z: "ㄗ", c: "ㄘ", s: "ㄙ",
};
const FINALS = {
  a: "ㄚ", o: "ㄛ", e: "ㄜ", ai: "ㄞ", ei: "ㄟ", ao: "ㄠ", ou: "ㄡ",
  an: "ㄢ", en: "ㄣ", ang: "ㄤ", eng: "ㄥ", er: "ㄦ", ong: "ㄨㄥ",
  i: "ㄧ", ia: "ㄧㄚ", ie: "ㄧㄝ", iao: "ㄧㄠ", iu: "ㄧㄡ", ian: "ㄧㄢ",
  in: "ㄧㄣ", iang: "ㄧㄤ", ing: "ㄧㄥ", iong: "ㄩㄥ",
  u: "ㄨ", ua: "ㄨㄚ", uo: "ㄨㄛ", uai: "ㄨㄞ", ui: "ㄨㄟ", uan: "ㄨㄢ",
  un: "ㄨㄣ", uang: "ㄨㄤ",
  v: "ㄩ", ve: "ㄩㄝ", van: "ㄩㄢ", vn: "ㄩㄣ",
};
// Âm tiết không có phụ âm đầu (viết bằng y/w)
const ZERO = {
  yi: "ㄧ", ya: "ㄧㄚ", yo: "ㄧㄛ", ye: "ㄧㄝ", yao: "ㄧㄠ", you: "ㄧㄡ", yan: "ㄧㄢ",
  yin: "ㄧㄣ", yang: "ㄧㄤ", ying: "ㄧㄥ", yong: "ㄩㄥ",
  yu: "ㄩ", yue: "ㄩㄝ", yuan: "ㄩㄢ", yun: "ㄩㄣ",
  wu: "ㄨ", wa: "ㄨㄚ", wo: "ㄨㄛ", wai: "ㄨㄞ", wei: "ㄨㄟ", wan: "ㄨㄢ",
  wen: "ㄨㄣ", wang: "ㄨㄤ", weng: "ㄨㄥ",
  a: "ㄚ", o: "ㄛ", e: "ㄜ", ai: "ㄞ", ei: "ㄟ", ao: "ㄠ", ou: "ㄡ",
  an: "ㄢ", en: "ㄣ", ang: "ㄤ", eng: "ㄥ", er: "ㄦ",
};
const TONE_MARK = { "̄": 1, "́": 2, "̌": 3, "̀": 4 };
const TONE_ZY = { 1: "", 2: "ˊ", 3: "ˇ", 4: "ˋ" };

/** Tách 1 âm tiết pinyin có dấu thành { base (không dấu, ü→v), tone (1–4, 5 = nhẹ) }. */
export function parseSyllable(syl) {
  let tone = 5;
  const nfd = syl.normalize("NFD").toLowerCase();
  let base = "";
  for (let i = 0; i < nfd.length; i++) {
    const ch = nfd[i];
    if (TONE_MARK[ch]) tone = TONE_MARK[ch];
    else if (ch === "̈") base = base.slice(0, -1) + "v"; // u + ¨ = ü
    else base += ch;
  }
  return { base: base.replace(/ü/g, "v"), tone };
}

/** Âm tiết không dấu → zhuyin không dấu thanh. Trả null nếu không phải âm tiết hợp lệ. */
export function baseToZhuyin(base) {
  if (ZERO[base]) return ZERO[base];
  const ini = base.slice(0, 2) in INITIALS && /^(zh|ch|sh)/.test(base) ? base.slice(0, 2) : base[0];
  if (!INITIALS[ini]) return null;
  let fin = base.slice(ini.length);
  // zhi chi shi ri zi ci si: vần "i" rỗng
  if (fin === "i" && /^(zh|ch|sh|r|z|c|s)$/.test(ini)) return INITIALS[ini];
  // j q x + u = ü
  if (/^[jqx]$/.test(ini) && fin.startsWith("u")) fin = "v" + fin.slice(1);
  if (fin === "ue" && /^[nl]$/.test(ini)) fin = "ve"; // nue/lue viết thiếu dấu
  return FINALS[fin] ? INITIALS[ini] + FINALS[fin] : null;
}

export function syllableToZhuyin(syl) {
  const { base, tone } = parseSyllable(syl);
  const zy = baseToZhuyin(base);
  if (!zy) return null;
  return tone === 5 ? "˙" + zy : zy + TONE_ZY[tone];
}

/** "lǚ jǐ xíng" (âm tiết cách nhau dấu cách) → "ㄌㄩˇ ㄐㄧˇ ㄒㄧㄥˊ". Trả null nếu có âm tiết lạ. */
export function pinyinToZhuyin(pinyin) {
  const out = pinyin.trim().split(/\s+/).map(syllableToZhuyin);
  return out.includes(null) ? null : out.join(" ");
}

/** Tách pinyin viết liền ("gōngzuò") thành đúng n âm tiết, có quay lui. Trả null nếu không tách được. */
export function splitJoined(pinyin, n) {
  const s = pinyin.normalize("NFC").replace(/['’\s]/g, "");
  const go = (rest, k) => {
    if (!rest) return k === 0 ? [] : null;
    if (k === 0) return null;
    for (let len = Math.min(6, rest.length); len >= 1; len--) {
      const head = rest.slice(0, len);
      if (!baseToZhuyin(parseSyllable(head).base)) continue;
      const tail = go(rest.slice(len), k - 1);
      if (tail) return [head, ...tail];
    }
    return null;
  };
  return go(s, n);
}
