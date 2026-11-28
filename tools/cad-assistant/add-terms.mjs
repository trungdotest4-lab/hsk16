// Nạp từ mới người dùng thêm trên trợ lý Windows vào data/cad-terms-tc.json rồi build lại dict-tc-offline.json.
// Trợ lý (app/cad-dich-app.ps1) ghi từ mới vào hàng chờ data/cad-terms-queue.json rồi gọi script này chạy ngầm,
// đọc 1 dòng JSON kết quả ở stdout và nạp lại từ điển vào bộ nhớ.
//
// Dùng: node --no-warnings tools/cad-assistant/add-terms.mjs [--queue f] [--terms f] [--dict f] [--bothu f]
//   (mặc định là các file trong tools/cad-assistant/data và src/data/bothu.json)
//
// Hàng chờ: { "format": "hsk16-cad-queue", "version": 1, "terms": [ { tc, pinyin, zhuyin, vi, category, context } ] }
//   pinyin gõ số thanh được ("gao1 cheng2"); để trống thì lấy từ pinyin-pro nếu máy có và đánh dấu cần kiểm.
// Kết quả: từ hợp lệ vào cad-terms-tc.json với confidence "user"; từ trùng thuật ngữ chuẩn bị bỏ qua;
// từ lỗi (pinyin sai...) ở lại hàng chờ kèm trường "error" để người dùng sửa.
import { existsSync, unlinkSync } from "node:fs";
import { parseArgs } from "node:util";
import { pathToFileURL } from "node:url";
import { CATEGORIES, PATHS, buildDict, checkTerms, formatTerms, loadPinyinPro, readJson, writeFileAtomic } from "./build-dict.mjs";
import { pinyinToZhuyin } from "./lib/zhuyin.mjs";
import { normalizeUserPinyin } from "./lib/pinyin-input.mjs";

// Ví dụ ngữ cảnh (context) khác không tính là sửa từ
const SAME_FIELDS = ["pinyin", "zhuyin", "vi", "category", "note", "autoPinyin"];

/** Đọc hàng chờ (thiếu file = rỗng). PowerShell 5.1 có thể ghi mảng 1 phần tử thành object đơn. */
export function readQueue(path) {
  if (!existsSync(path)) return [];
  const q = readJson(path);
  const list = Array.isArray(q) ? q : Array.isArray(q.terms) ? q.terms : q.terms ? [q.terms] : [];
  return list.filter((x) => x && typeof x === "object");
}

/** Chuẩn hóa 1 mục hàng chờ thành thuật ngữ. Trả { term, warnings } hoặc { error }. */
export function toUserTerm(item, { pinyinPro = null, today }) {
  const tc = String(item.tc ?? "").normalize("NFKC").replace(/\s+/g, "");
  if (!/^\p{Script=Han}{1,12}$/u.test(tc)) return { error: `"${tc}" phải là 1–12 chữ Hán, không lẫn số hay chữ Latin` };
  const vi = String(item.vi ?? "").trim();
  if (!vi) return { error: "chưa có nghĩa tiếng Việt" };
  const ref = pinyinPro ? pinyinPro(tc, { type: "array" }) : null;
  const py = normalizeUserPinyin(item.pinyin, tc, ref);
  if (py.error) return { error: py.error };
  const zyIn = String(item.zhuyin ?? "").trim().replace(/\s+/g, " ");
  let zhuyin = zyIn;
  if (py.pinyin) {
    zhuyin = pinyinToZhuyin(py.pinyin);
    if (zyIn && zyIn !== zhuyin) return { error: `zhuyin "${zyIn}" không khớp pinyin "${py.pinyin}" (theo pinyin phải là "${zhuyin}")` };
  }
  const term = { tc, pinyin: py.pinyin, zhuyin, vi, category: CATEGORIES.includes(item.category) ? item.category : "ghi chú", confidence: "user" };
  if (py.auto) {
    term.autoPinyin = true;
    term.note = "Pinyin lấy tự động từ pinyin-pro (cách đọc đại lục), chưa kiểm.";
  }
  term.added = today;
  const ctx = String(item.context ?? "").trim();
  if (ctx && ctx !== tc) term.context = ctx.slice(0, 60);
  const { errors, warnings } = checkTerms([term], { pinyinPro });
  if (errors.length) return { error: errors.join("; ") };
  return { term, warnings };
}

/** Áp hàng chờ vào danh sách thuật ngữ (không ghi file). */
export function applyQueue(terms, queue, { pinyinPro = null, today = new Date().toLocaleDateString("sv-SE") } = {}) {
  const out = terms.map((t) => ({ ...t }));
  const r = { terms: out, added: [], updated: [], unchanged: [], skipped: [], rejected: [], warnings: [] };
  for (const item of queue) {
    const { term, warnings, error } = toUserTerm(item, { pinyinPro, today });
    if (error) { r.rejected.push({ ...item, error }); continue; }
    r.warnings.push(...warnings);
    const k = out.findIndex((t) => t.tc === term.tc);
    if (k < 0) { out.push(term); r.added.push(term.tc); continue; }
    const old = out[k];
    if (old.confidence !== "user") { r.skipped.push({ tc: term.tc, reason: `đã có trong danh sách chuẩn: ${old.vi}` }); continue; }
    if (SAME_FIELDS.every((f) => (old[f] ?? null) === (term[f] ?? null))) { r.unchanged.push(term.tc); continue; }
    out[k] = { ...term, context: term.context ?? old.context, added: old.added ?? term.added, updated: today };
    if (!out[k].context) delete out[k].context;
    r.updated.push(term.tc);
  }
  return r;
}

async function main() {
  const { values: a } = parseArgs({ options: { queue: { type: "string" }, terms: { type: "string" }, dict: { type: "string" }, bothu: { type: "string" } } });
  const P = { queue: a.queue ?? PATHS.queue, terms: a.terms ?? PATHS.terms, dict: a.dict ?? PATHS.dict, bothu: a.bothu ?? PATHS.bothu };
  const queue = readQueue(P.queue);
  const pinyinPro = await loadPinyinPro();
  const src = readJson(P.terms);
  const r = applyQueue(src.terms, queue, { pinyinPro });
  const changed = r.added.length + r.updated.length > 0;
  let count = null;
  if (changed) {
    const full = checkTerms(r.terms, { pinyinPro });
    if (full.errors.length) throw new Error(`cad-terms-tc.json có lỗi, chưa ghi gì: ${full.errors.slice(0, 5).join("; ")}`);
    const radicals = existsSync(P.bothu) ? readJson(P.bothu) : null;
    const { dict } = buildDict(r.terms, { radicals, baseDict: radicals ? null : readJson(P.dict) });
    // Ghi từ điển trước, file nguồn sau: nếu dừng giữa chừng thì hàng chờ vẫn còn, lần sau chạy lại được
    writeFileAtomic(P.dict, JSON.stringify(dict) + "\n");
    writeFileAtomic(P.terms, formatTerms({ ...src, terms: r.terms }));
    count = dict.count;
  }
  if (r.rejected.length) writeFileAtomic(P.queue, JSON.stringify({ format: "hsk16-cad-queue", version: 1, terms: r.rejected }, null, 2) + "\n");
  else if (existsSync(P.queue)) unlinkSync(P.queue);
  return {
    ok: true,
    added: r.added, updated: r.updated, unchanged: r.unchanged, skipped: r.skipped,
    rejected: r.rejected.map((x) => ({ tc: x.tc, error: x.error })),
    warnings: r.warnings, dictCount: count, rebuilt: changed, pinyinPro: !!pinyinPro,
  };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  // stdout chỉ có đúng 1 dòng JSON để trợ lý PowerShell đọc
  try { process.stdout.write(JSON.stringify(await main()) + "\n"); }
  catch (e) { process.stdout.write(JSON.stringify({ ok: false, error: e.message }) + "\n"); process.exitCode = 1; }
}
