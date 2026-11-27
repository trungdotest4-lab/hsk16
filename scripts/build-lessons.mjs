// Sinh dữ liệu bài học "Giáo trình Hán ngữ" từ bảng từ vựng đã chép tay.
// Nguồn: scripts/lessons/quyenN.tsv, mỗi dòng gồm:
//   bài <tab> chữ Hán <tab> pinyin <tab> từ loại <tab> nghĩa Việt
// Chép từ "Bảng từ vựng" và "Bảng danh từ riêng" ở cuối mỗi quyển.
// Từ loại "专" là danh từ riêng (tên người, địa danh).
// Đầu ra: src/data/lessons/quyenN.json
//
// Script tự kiểm tra:
// - Dòng phải đủ 5 cột và số bài phải nằm trong khoảng bài của quyển.
// - Không có mục trùng (cùng bài, cùng chữ, cùng pinyin).
// - So pinyin với scripts/source/hsk-all.json (từ điển HSK 3.0) để bắt lỗi
//   chép sai thanh điệu. Chạy với --check để in danh sách lệch.
// - Ca đối chứng: một mục cố ý sai thanh (爸爸 bābā) phải bị bắt. Nếu không
//   bắt được thì phép kiểm hỏng và script dừng.
import { readFileSync, writeFileSync, existsSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..");
const CHECK = process.argv.includes("--check");

// Khoảng số bài in trong từng quyển (sách đánh số bài như vậy)
const RANGES = { 1: [1, 15], 2: [16, 30], 4: [11, 20] };

// Từ điển pinyin: chữ Hán -> tập các cách đọc (đã chuẩn hoá)
const dict = new Map();
for (const e of JSON.parse(readFileSync(join(ROOT, "scripts/source/hsk-all.json"), "utf8"))) {
  const set = dict.get(e.simplified) ?? new Set();
  for (const f of e.forms ?? []) set.add(norm(f.transcriptions?.pinyin ?? ""));
  dict.set(e.simplified, set);
}

function norm(p) {
  return p.normalize("NFC").toLowerCase().replace(/[\s'’·-]/g, "");
}

// Bỏ dấu thanh để phân biệt "lệch thanh" với "khác hẳn" (thường là đa âm)
function toneless(p) {
  return norm(p).normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/ü/g, "u");
}

function pinyinIssue(h, p) {
  const known = dict.get(h);
  if (!known || known.size === 0) return null; // từ không có trong từ điển: không kiểm được
  if (known.has(norm(p))) return null;
  const sameLetters = [...known].some((k) => toneless(k) === toneless(p));
  return { h, p, dict: [...known].join(" / "), kind: sameLetters ? "thanh" : "khác" };
}

// Ca đối chứng bắt buộc phải bị bắt
if (!pinyinIssue("爸爸", "bābā")) {
  console.error("LỖI: phép kiểm pinyin không bắt được ca đối chứng 爸爸 bābā");
  process.exit(1);
}

for (const [qStr, [lo, hi]] of Object.entries(RANGES)) {
  const q = Number(qStr);
  const src = join(ROOT, `scripts/lessons/quyen${q}.tsv`);
  if (!existsSync(src)) continue;
  const lessons = new Map();
  const seen = new Set();
  const errors = [];
  const issues = [];
  let checked = 0;
  readFileSync(src, "utf8").split("\n").forEach((line, i) => {
    if (!line.trim() || line.startsWith("#")) return;
    const cols = line.split("\t");
    if (cols.length !== 5) return errors.push(`dòng ${i + 1}: cần 5 cột, có ${cols.length}`);
    const [nStr, h, p, pos, vi] = cols.map((c) => c.trim());
    const n = Number(nStr);
    if (!Number.isInteger(n) || n < lo || n > hi) errors.push(`dòng ${i + 1}: số bài ${nStr} ngoài ${lo}-${hi}`);
    if (!h || !p || !vi) errors.push(`dòng ${i + 1}: thiếu chữ/pinyin/nghĩa`);
    const key = `${n}|${h}|${p}`;
    if (seen.has(key)) errors.push(`dòng ${i + 1}: trùng ${h} ở bài ${n}`);
    seen.add(key);
    const w = { h, p, vi };
    if (pos === "专") w.proper = true;
    else if (pos) w.pos = pos;
    if (!w.proper) {
      if (dict.get(h)?.size) checked++;
      const iss = pinyinIssue(h, p);
      if (iss) issues.push({ n, ...iss });
    }
    if (!lessons.has(n)) lessons.set(n, []);
    lessons.get(n).push(w);
  });
  if (errors.length) {
    console.error(`Quyển ${q}:\n  ` + errors.join("\n  "));
    process.exit(1);
  }
  const out = [...lessons.keys()].sort((a, b) => a - b).map((n) => ({ n, words: lessons.get(n) }));
  const missing = [];
  for (let n = lo; n <= hi; n++) if (!lessons.has(n)) missing.push(n);
  writeFileSync(join(ROOT, `src/data/lessons/quyen${q}.json`), JSON.stringify(out));
  const total = out.reduce((s, l) => s + l.words.length, 0);
  console.log(
    `Quyển ${q}: ${total} từ, ${out.length} bài` +
      (missing.length ? ` (THIẾU bài ${missing.join(", ")})` : "") +
      `, đối chiếu được ${checked} mục, ${issues.length} mục pinyin lệch từ điển`,
  );
  if (CHECK) for (const x of issues) console.log(`  [${x.kind}] bài ${x.n} ${x.h}: sách ${x.p} | từ điển ${x.dict}`);
}
