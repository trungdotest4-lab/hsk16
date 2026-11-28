// Gộp thuật ngữ CAD phồn thể (data/cad-terms-tc.json) với dữ liệu phồn thể của trang /bothu
// (src/data/bothu.json: 214 bộ thủ + từ ví dụ) thành data/dict-tc-offline.json.
// Không đọc dữ liệu HSK giản thể (src/data/hsk/).
//
// Dùng (chạy từ gốc repo):
//   node --no-warnings tools/cad-assistant/build-dict.mjs                # kiểm rồi sinh từ điển
//   node --no-warnings tools/cad-assistant/build-dict.mjs --fill-zhuyin  # điền zhuyin trống vào file nguồn
import { readFileSync, writeFileSync } from "node:fs";
import { pinyin as pinyinPro } from "pinyin-pro";
import { pinyinToZhuyin, parseSyllable } from "./lib/zhuyin.mjs";

const TERMS = new URL("./data/cad-terms-tc.json", import.meta.url);
const BOTHU = new URL("../../src/data/bothu.json", import.meta.url);
const OUT = new URL("./data/dict-tc-offline.json", import.meta.url);

const CATEGORIES = ["vật liệu", "gia công", "lắp đặt", "ghi chú"];
const CONFIDENCE = ["high", "check"];
// Chữ giản thể dễ lẫn vào thuật ngữ ngành nhôm kính; gặp là báo lỗi
// (chỉ ghi chữ mà dạng phồn thể khác hẳn; 螺, 吊, 孔… viết giống nhau ở hai dạng nên không có ở đây)
const SIMPLIFIED = "铝钢锈镀锌层胶结构复强涂装处图详线间准为现场丝垫胀锚预钻边阳极体缝调样横竖们这个说时书车门电话语学东长发会来见风马钱铁机关开头问题请让认识读写买卖贵对错难过还进远运动国团园员听乐节";
// Chữ đa âm mà pinyin-pro chọn sai cách đọc cho thuật ngữ kỹ thuật: đã duyệt, lý do ghi ở note của từ
const ACCEPT_READING = new Set(["公差"]);

const toneless = (s) => s.split(/\s+/).map((x) => parseSyllable(x).base).join(" ");

/** Kiểm file nguồn thuật ngữ. Trả { errors, toneDiffs }. */
export function checkTerms(terms) {
  const errors = [];
  const toneDiffs = [];
  const seen = new Set();
  for (const t of terms) {
    const tag = t.tc ?? "(thiếu tc)";
    for (const f of ["tc", "pinyin", "zhuyin", "vi", "category", "confidence"])
      if (!t[f]) errors.push(`${tag}: thiếu ${f}`);
    if (!t.tc || !t.pinyin) continue;
    if (seen.has(t.tc)) errors.push(`${tag}: trùng`);
    seen.add(t.tc);
    if (!/^\p{Script=Han}+$/u.test(t.tc)) errors.push(`${tag}: tc phải toàn chữ Hán`);
    const simp = [...t.tc].filter((c) => SIMPLIFIED.includes(c));
    if (simp.length) errors.push(`${tag}: có chữ giản thể ${simp.join("")}`);
    if (t.category && !CATEGORIES.includes(t.category)) errors.push(`${tag}: category lạ "${t.category}"`);
    if (t.confidence && !CONFIDENCE.includes(t.confidence)) errors.push(`${tag}: confidence lạ "${t.confidence}"`);
    if (t.confidence === "check" && !t.note) errors.push(`${tag}: confidence=check phải ghi lý do ở note`);
    const syl = t.pinyin.trim().split(/\s+/);
    if (syl.length !== [...t.tc].length) errors.push(`${tag}: ${syl.length} âm tiết pinyin cho ${[...t.tc].length} chữ`);
    const zy = pinyinToZhuyin(t.pinyin);
    if (!zy) errors.push(`${tag}: pinyin "${t.pinyin}" có âm tiết không hợp lệ`);
    else if (t.zhuyin && t.zhuyin !== zy) errors.push(`${tag}: zhuyin "${t.zhuyin}" khác bản sinh từ pinyin "${zy}"`);
    // So với pinyin-pro (chuẩn đại lục): chữ cái phải khớp; khác thanh thì phải có note giải thích
    const ref = pinyinPro(t.tc, { type: "array" }).join(" ");
    if (toneless(t.pinyin) !== toneless(ref)) {
      if (!ACCEPT_READING.has(t.tc) || !t.note) errors.push(`${tag}: pinyin "${t.pinyin}" khác tham chiếu "${ref}"`);
      else toneDiffs.push(`${tag}: ${t.pinyin} (pinyin-pro: ${ref}, khác chữ cái, đã duyệt)`);
    } else if (t.pinyin !== ref) {
      toneDiffs.push(`${tag}: ${t.pinyin} (pinyin-pro: ${ref})`);
      if (!t.note) errors.push(`${tag}: khác thanh so với pinyin-pro "${ref}" mà không có note`);
    }
  }
  return { errors, toneDiffs };
}

/**
 * Gộp thành map từ → mảng nghĩa. Thuật ngữ CAD đứng trước, bỏ nghĩa trùng.
 * Từ ví dụ bộ thủ không phải toàn chữ Hán (dữ liệu hỏng) bị bỏ qua và trả về trong `skipped`.
 */
export function buildEntries(terms, radicals) {
  const entries = {};
  const skipped = [];
  const add = (key, e) => {
    const list = (entries[key] ??= []);
    if (!list.some((x) => x.vi === e.vi && x.src === e.src)) list.push(e);
  };
  for (const t of terms) {
    const e = { p: t.pinyin, z: t.zhuyin, vi: t.vi, cat: t.category, src: "cad" };
    if (t.confidence === "check") e.check = true;
    if (t.note) e.note = t.note;
    add(t.tc, e);
  }
  for (const r of radicals) {
    const rad = { p: r.radical_pinyin, z: r.radical_zhuyin, vi: r.short_meaning, hv: r.han_viet, cat: "bộ thủ", kx: r.kx, src: "bothu" };
    add(r.glyph, rad);
    if (r.variant) add(r.variant, { ...rad, vi: `${r.short_meaning} (dạng biến thể của bộ ${r.glyph})` });
    for (const ex of r.examples) {
      if (!/^\p{Script=Han}+$/u.test(ex.word)) { skipped.push(`bộ #${r.kx} ${r.glyph}: "${ex.word}"`); continue; }
      add(ex.word, { p: ex.pinyin, z: ex.zhuyin, vi: ex.vi, cat: "từ ví dụ bộ thủ", src: "bothu" });
    }
  }
  return { entries, skipped };
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const src = JSON.parse(readFileSync(TERMS, "utf8"));

  if (process.argv.includes("--fill-zhuyin")) {
    let n = 0;
    for (const t of src.terms) if (!t.zhuyin) { t.zhuyin = pinyinToZhuyin(t.pinyin) ?? ""; n++; }
    writeFileSync(TERMS, JSON.stringify(src, null, 2).replace(/\n {4}\{\n([\s\S]*?)\n {4}\}/g, (_, body) =>
      "\n    { " + body.trim().split(/,\n\s*/).join(", ") + " }") + "\n");
    console.log(`Đã điền zhuyin cho ${n} thuật ngữ.`);
    process.exit(0);
  }

  // Ca đối chứng: bản cố ý sai phải bị bắt đủ 5 lỗi, nếu không thì phép kiểm hỏng
  const bad = structuredClone(src.terms);
  bad[0].tc = "铝板"; // chữ giản thể
  bad[1].pinyin = "lǚ jǐ"; // thiếu âm tiết
  bad[2].zhuyin = "ㄌㄩˇ"; // zhuyin sai
  bad[3].category = "khác"; // category lạ
  bad[4].pinyin = "bù xiù gēng"; // sai chữ cái so với tham chiếu
  if (checkTerms(bad).errors.length < 5) {
    console.error("LỖI: phép kiểm không bắt được ca đối chứng");
    process.exit(1);
  }

  const { errors, toneDiffs } = checkTerms(src.terms);
  if (toneDiffs.length) console.log(`Khác thanh so với pinyin-pro (đã có note):\n  ${toneDiffs.join("\n  ")}`);
  if (errors.length) {
    console.error(`${errors.length} lỗi trong cad-terms-tc.json:\n  ${errors.join("\n  ")}`);
    process.exit(1);
  }

  const radicals = JSON.parse(readFileSync(BOTHU, "utf8"));
  const { entries, skipped } = buildEntries(src.terms, radicals);
  if (skipped.length) console.warn(`Bỏ qua ${skipped.length} từ ví dụ hỏng trong bothu.json (cần sửa ở scripts/bothu/):\n  ${skipped.join("\n  ")}`);
  const keys = Object.keys(entries);
  const dict = {
    version: 1,
    sources: {
      cad: { file: "tools/cad-assistant/data/cad-terms-tc.json", terms: src.terms.length, check: src.terms.filter((t) => t.confidence === "check").length },
      bothu: { file: "src/data/bothu.json", radicals: radicals.length, examples: radicals.reduce((s, r) => s + r.examples.length, 0) },
    },
    count: keys.length,
    maxLen: Math.max(...keys.map((k) => [...k].length)),
    entries,
  };
  writeFileSync(OUT, JSON.stringify(dict) + "\n");
  const bytes = Buffer.byteLength(JSON.stringify(dict));
  console.log(`Đã ghi dict-tc-offline.json: ${keys.length} mục (${src.terms.length} thuật ngữ CAD, ${src.terms.filter((t) => t.confidence === "check").length} cần kiểm), maxLen ${dict.maxLen}, ${(bytes / 1024).toFixed(1)} KB.`);
}
