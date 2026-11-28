// Gộp thuật ngữ CAD phồn thể (data/cad-terms-tc.json) với dữ liệu phồn thể của trang /bothu
// (src/data/bothu.json: 214 bộ thủ + từ ví dụ) thành data/dict-tc-offline.json.
// Không đọc dữ liệu HSK giản thể (src/data/hsk/).
//
// Dùng (chạy từ gốc repo):
//   node --no-warnings tools/cad-assistant/build-dict.mjs                # kiểm rồi sinh từ điển
//   node --no-warnings tools/cad-assistant/build-dict.mjs --fill-zhuyin  # điền zhuyin trống vào file nguồn
//
// Chạy được cả khi chỉ chép thư mục tools/cad-assistant sang máy khác:
//  - không có src/data/bothu.json: lấy phần bộ thủ từ dict-tc-offline.json hiện có;
//  - không có pinyin-pro (chưa npm install): bỏ qua bước so cách đọc với pinyin-pro.
// Từ người dùng thêm trên máy Windows (confidence "user") do add-terms.mjs ghi vào, kiểm nhẹ hơn.
import { readFileSync, writeFileSync, renameSync, existsSync } from "node:fs";
import { fileURLToPath, pathToFileURL } from "node:url";
import { pinyinToZhuyin, parseSyllable } from "./lib/zhuyin.mjs";

const here = (p) => fileURLToPath(new URL(p, import.meta.url));
export const PATHS = {
  terms: here("./data/cad-terms-tc.json"),
  bothu: here("../../src/data/bothu.json"),
  dict: here("./data/dict-tc-offline.json"),
  queue: here("./data/cad-terms-queue.json"),
};

export const CATEGORIES = ["vật liệu", "gia công", "lắp đặt", "ghi chú"];
const CONFIDENCE = ["high", "check", "user"];
// Chữ giản thể dễ lẫn vào thuật ngữ ngành nhôm kính; gặp là báo lỗi
// (chỉ ghi chữ mà dạng phồn thể khác hẳn; 螺, 吊, 孔… viết giống nhau ở hai dạng nên không có ở đây)
const SIMPLIFIED = "铝钢锈镀锌层胶结构复强涂装处图详线间准为现场丝垫胀锚预钻边阳极体缝调样横竖们这个说时书车门电话语学东长发会来见风马钱铁机关开头问题请让认识读写买卖贵对错难过还进远运动国团园员听乐节";
// Chữ đa âm mà pinyin-pro chọn sai cách đọc cho thuật ngữ kỹ thuật: đã duyệt, lý do ghi ở note của từ
const ACCEPT_READING = new Set(["公差"]);

const toneless = (s) => s.split(/\s+/).map((x) => parseSyllable(x).base).join(" ");

/** Nạp pinyin-pro nếu máy có (devDependency của repo). Trả hàm pinyin hoặc null. */
export async function loadPinyinPro() {
  try { return (await import("pinyin-pro")).pinyin; } catch { return null; }
}

/** Kiểm file nguồn thuật ngữ. Trả { errors, toneDiffs, warnings }. */
export function checkTerms(terms, { pinyinPro = null } = {}) {
  const errors = [];
  const toneDiffs = [];
  const warnings = [];
  const seen = new Set();
  for (const t of terms) {
    const tag = t.tc ?? "(thiếu tc)";
    const user = t.confidence === "user";
    const required = user ? ["tc", "vi", "category", "confidence"] : ["tc", "pinyin", "zhuyin", "vi", "category", "confidence"];
    for (const f of required) if (!t[f]) errors.push(`${tag}: thiếu ${f}`);
    if (!t.tc) continue;
    if (seen.has(t.tc)) errors.push(`${tag}: trùng`);
    seen.add(t.tc);
    if (!/^\p{Script=Han}+$/u.test(t.tc)) errors.push(`${tag}: tc phải toàn chữ Hán`);
    const simp = [...t.tc].filter((c) => SIMPLIFIED.includes(c));
    if (simp.length) (user ? warnings : errors).push(`${tag}: có chữ giản thể ${simp.join("")}`);
    if (t.category && !CATEGORIES.includes(t.category)) errors.push(`${tag}: category lạ "${t.category}"`);
    if (t.confidence && !CONFIDENCE.includes(t.confidence)) errors.push(`${tag}: confidence lạ "${t.confidence}"`);
    if (t.confidence === "check" && !t.note) errors.push(`${tag}: confidence=check phải ghi lý do ở note`);
    if (!t.pinyin) continue; // chỉ từ người dùng thêm mới được thiếu pinyin
    const syl = t.pinyin.trim().split(/\s+/);
    if (syl.length !== [...t.tc].length) errors.push(`${tag}: ${syl.length} âm tiết pinyin cho ${[...t.tc].length} chữ`);
    const zy = pinyinToZhuyin(t.pinyin);
    if (!zy) errors.push(`${tag}: pinyin "${t.pinyin}" có âm tiết không hợp lệ`);
    else if (t.zhuyin !== zy) errors.push(`${tag}: zhuyin "${t.zhuyin}" khác bản sinh từ pinyin "${zy}"`);
    if (!pinyinPro) continue;
    // So với pinyin-pro (chuẩn đại lục): chữ cái phải khớp; khác thanh thì phải có note giải thích.
    // Từ người dùng thêm: chỉ cảnh báo, người dùng tự quyết cách đọc.
    const ref = pinyinPro(t.tc, { type: "array" }).join(" ");
    if (user) {
      if (!t.autoPinyin && t.pinyin !== ref) warnings.push(`${tag}: pinyin "${t.pinyin}" khác pinyin-pro "${ref}"`);
    } else if (toneless(t.pinyin) !== toneless(ref)) {
      if (!ACCEPT_READING.has(t.tc) || !t.note) errors.push(`${tag}: pinyin "${t.pinyin}" khác tham chiếu "${ref}"`);
      else toneDiffs.push(`${tag}: ${t.pinyin} (pinyin-pro: ${ref}, khác chữ cái, đã duyệt)`);
    } else if (t.pinyin !== ref) {
      toneDiffs.push(`${tag}: ${t.pinyin} (pinyin-pro: ${ref})`);
      if (!t.note) errors.push(`${tag}: khác thanh so với pinyin-pro "${ref}" mà không có note`);
    }
  }
  return { errors, toneDiffs, warnings };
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
    if (t.confidence === "check" || t.autoPinyin) e.check = true;
    if (t.confidence === "user") e.user = true;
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

/**
 * Sinh đối tượng từ điển. radicals: nội dung bothu.json; nếu không có thì baseDict (từ điển cũ):
 * giữ mọi mục không phải CAD của nó, thay phần CAD bằng terms.
 */
export function buildDict(terms, { radicals = null, baseDict = null } = {}) {
  let entries, skipped = [], bothu;
  if (radicals) {
    ({ entries, skipped } = buildEntries(terms, radicals));
    bothu = { file: "src/data/bothu.json", radicals: radicals.length, examples: radicals.reduce((s, r) => s + r.examples.length, 0) };
  } else if (baseDict) {
    ({ entries } = buildEntries(terms, []));
    for (const [k, list] of Object.entries(baseDict.entries))
      for (const e of list) if (e.src !== "cad") (entries[k] ??= []).push(e);
    bothu = baseDict.sources?.bothu;
  } else throw new Error("cần bothu.json hoặc từ điển cũ để lấy phần bộ thủ");
  const keys = Object.keys(entries);
  const cad = { file: "tools/cad-assistant/data/cad-terms-tc.json", terms: terms.length, check: terms.filter((t) => t.confidence === "check").length };
  const user = terms.filter((t) => t.confidence === "user").length;
  if (user) cad.user = user;
  const dict = { version: 1, sources: { cad, bothu }, count: keys.length, maxLen: Math.max(...keys.map((k) => [...k].length)), entries };
  return { dict, skipped };
}

/** Ghi file nguồn thuật ngữ đúng định dạng đang dùng: mỗi thuật ngữ 1 dòng. */
export function formatTerms(src) {
  return JSON.stringify(src, null, 2).replace(/\n {4}\{\n([\s\S]*?)\n {4}\}/g, (_, body) =>
    "\n    { " + body.trim().split(/,\n\s*/).join(", ") + " }") + "\n";
}

/** Ghi qua file tạm rồi đổi tên: ứng dụng trợ lý không bao giờ đọc phải file ghi dở. */
export function writeFileAtomic(path, text) {
  const tmp = `${path}.${process.pid}.tmp`;
  writeFileSync(tmp, text);
  renameSync(tmp, path);
}

export const readJson = (path) => JSON.parse(readFileSync(path, "utf8").replace(/^\uFEFF/, ""));

async function main() {
  const src = readJson(PATHS.terms);

  if (process.argv.includes("--fill-zhuyin")) {
    let n = 0;
    for (const t of src.terms) if (!t.zhuyin && t.pinyin) { t.zhuyin = pinyinToZhuyin(t.pinyin) ?? ""; n++; }
    writeFileAtomic(PATHS.terms, formatTerms(src));
    console.log(`Đã điền zhuyin cho ${n} thuật ngữ.`);
    return;
  }

  const pinyinPro = await loadPinyinPro();
  if (!pinyinPro) console.warn("Không có pinyin-pro (chưa npm install): bỏ qua bước so cách đọc với pinyin-pro.");

  // Ca đối chứng: bản cố ý sai phải bị bắt đủ lỗi, nếu không thì phép kiểm hỏng
  const bad = structuredClone(src.terms.filter((t) => t.confidence !== "user"));
  bad[0].tc = "铝板"; // chữ giản thể
  bad[1].pinyin = "lǚ jǐ"; // thiếu âm tiết
  bad[2].zhuyin = "ㄌㄩˇ"; // zhuyin sai
  bad[3].category = "khác"; // category lạ
  bad[4].pinyin = "bù xiù gēng"; // sai chữ cái so với tham chiếu (chỉ bắt được khi có pinyin-pro)
  if (checkTerms(bad, { pinyinPro }).errors.length < (pinyinPro ? 5 : 4)) {
    console.error("LỖI: phép kiểm không bắt được ca đối chứng");
    process.exit(1);
  }

  const { errors, toneDiffs, warnings } = checkTerms(src.terms, { pinyinPro });
  if (toneDiffs.length) console.log(`Khác thanh so với pinyin-pro (đã có note):\n  ${toneDiffs.join("\n  ")}`);
  if (warnings.length) console.log(`Lưu ý ở từ người dùng thêm:\n  ${warnings.join("\n  ")}`);
  if (errors.length) {
    console.error(`${errors.length} lỗi trong cad-terms-tc.json:\n  ${errors.join("\n  ")}`);
    process.exit(1);
  }

  const radicals = existsSync(PATHS.bothu) ? readJson(PATHS.bothu) : null;
  if (!radicals) console.warn("Không thấy src/data/bothu.json: lấy phần bộ thủ từ dict-tc-offline.json hiện có.");
  const { dict, skipped } = buildDict(src.terms, { radicals, baseDict: radicals ? null : readJson(PATHS.dict) });
  if (skipped.length) console.warn(`Bỏ qua ${skipped.length} từ ví dụ hỏng trong bothu.json (cần sửa ở scripts/bothu/):\n  ${skipped.join("\n  ")}`);
  const json = JSON.stringify(dict);
  writeFileAtomic(PATHS.dict, json + "\n");
  const nCheck = src.terms.filter((t) => t.confidence === "check").length;
  const nUser = src.terms.filter((t) => t.confidence === "user").length;
  console.log(`Đã ghi dict-tc-offline.json: ${dict.count} mục (${src.terms.length} thuật ngữ CAD, ${nCheck} cần kiểm, ${nUser} do người dùng thêm), maxLen ${dict.maxLen}, ${(Buffer.byteLength(json) / 1024).toFixed(1)} KB.`);
}

// So bằng URL để đúng cả trên Windows (process.argv[1] là C:\..., import.meta.url là file:///C:/...)
if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) await main();
