// Giả lập trọn luồng "quét từ mới bản vẽ → thêm nghĩa → nạp lại từ điển" trên máy dev (không cần AutoCAD, Windows):
//   1. Lệnh DQ: bản vẽ giả lập chạy qua đúng mã cad-dich.lsp → nội dung %TEMP%\cad_scan_new.txt
//   2. Trợ lý: đọc file quét, lọc số đo, tìm cụm chưa có nghĩa, xếp theo số lần
//   3. Người dùng gõ nghĩa → hàng chờ → add-terms.mjs (chạy như trợ lý gọi: tiến trình node riêng)
//      → ghi cad-terms-tc.json → build lại dict-tc-offline.json
//   4. Nạp lại từ điển: tra ra nghĩa ngay, cụm không còn trong danh sách từ mới
// Mọi thao tác ghi đều làm trên bản sao trong thư mục tạm; file dữ liệu thật không bị đụng tới.
// Dùng (từ gốc repo): node --no-warnings tools/cad-assistant/test-flow.mjs
import { execFileSync } from "node:child_process";
import { copyFileSync, mkdtempSync, readFileSync, rmSync, writeFileSync, existsSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { createHash } from "node:crypto";
import { fileURLToPath } from "node:url";
import { performance } from "node:perf_hooks";
import { loadDict, lookup, segment } from "./lib/lookup.mjs";
import { extractCandidates, parseScan, scanRuns } from "./lib/scan.mjs";
import { lispScanLines, scanFileContent } from "./lib/sample-scan.mjs";
import { markTone, normalizeUserPinyin } from "./lib/pinyin-input.mjs";
import { checkTerms, loadPinyinPro, PATHS } from "./build-dict.mjs";

let fails = 0;
const ok = (cond, msg) => { console.log(`${cond ? "ĐẠT " : "TRƯỢT"}  ${msg}`); if (!cond) fails++; };
const show = (x) => JSON.stringify(x);
const hash = (p) => createHash("sha256").update(readFileSync(p)).digest("hex");
const realHashes = [PATHS.terms, PATHS.dict].map(hash);
const pinyinPro = await loadPinyinPro();

// ---------- 0. Chuẩn hóa pinyin người dùng gõ ----------
const ref = (tc) => (pinyinPro ? pinyinPro(tc, { type: "array" }) : null);
const PY = [
  ["gao1 cheng2", "高程", "gāo chéng", "số thanh cách nhau"],
  ["gao1cheng2", "高程", "gāo chéng", "số thanh viết liền"],
  ["GAO1 CHENG2", "高程", "gāo chéng", "chữ hoa"],
  ["lv3 ban3", "鋁板", "lǚ bǎn", "v = ü"],
  ["lu:3 ban3", "鋁板", "lǚ bǎn", "u: = ü"],
  ["gāochéng", "高程", "gāo chéng", "có dấu viết liền"],
  ["bo1 li5", "玻璃", "bō li", "số 5 = thanh nhẹ"],
  ["dou3 liu4 gui4 lve4", "抖六貴略", "dǒu liù guì lüè", "vị trí dấu: ou, iu, ui, üe"],
];
for (const [inp, tc, want, label] of PY) {
  const r = normalizeUserPinyin(inp, tc, ref(tc));
  ok(r.pinyin === want && !r.auto, `pinyin ${label}: "${inp}" → "${r.pinyin ?? r.error}"`);
}
ok(normalizeUserPinyin("qiang2", "牆底部", null).error?.includes("1 âm tiết"), "pinyin thiếu âm tiết bị từ chối");
ok(!!normalizeUserPinyin("xyz1 cheng2", "高程", null).error, "âm tiết lạ bị từ chối");
ok(!!normalizeUserPinyin("gao cheng", "高程", null).error, "không có thanh, không có pinyin-pro: từ chối, yêu cầu gõ số thanh");
ok(normalizeUserPinyin("", "高程", null).pinyin === "", "để trống, không có pinyin-pro: để trống");
if (pinyinPro) {
  const r = normalizeUserPinyin("", "高程", ref("高程"));
  ok(r.auto && r.pinyin === "gāo chéng", `để trống, có pinyin-pro: tự lấy "${r.pinyin}" và đánh dấu tự động`);
  const r2 = normalizeUserPinyin("gao cheng", "高程", ref("高程"));
  ok(r2.auto && r2.pinyin === "gāo chéng", "gõ không dấu khớp chữ cái pinyin-pro: lấy thanh từ pinyin-pro");
}
ok(markTone("liu", 4) === "liù" && markTone("gui", 4) === "guì" && markTone("xiong", 2) === "xióng", "đặt dấu thanh: liù guì xióng");
ok(normalizeUserPinyin("gao1 cheng2", "高程", null).pinyin !== "gāo chěng", "đối chứng: kỳ vọng sai thanh phải trượt");

// ---------- 1. Lệnh DQ trên bản vẽ giả lập ----------
const lines = lispScanLines();
const content = scanFileContent(lines);
ok(lines[0].startsWith("#CADSCAN\t1\tA棟立面圖.dwg\t8"), `dòng đầu file quét: ${show(lines[0])}`);
ok(lines.includes("3\t牆底部高程"), "3 đối tượng 牆底部高程+536.5 / +551.5 / +413 gom thành 1 dòng, đếm 3 lần");
ok(!/536\.5|551\.5|413|cb9-2|mm|\\[fPCA]/.test(content), "file quét không còn số đo, ký hiệu cb9-2, mã định dạng MTEXT");
ok(lines.length === 5, `5 dòng (1 tiêu đề + 4 chuỗi khác nhau), được ${lines.length}`);

// ---------- 2. Trợ lý tìm cụm chưa có nghĩa ----------
const dict0 = loadDict();
const scan = parseScan(content);
let t0 = performance.now();
const cand0 = extractCandidates(dict0, scan.lines);
const scanMs = performance.now() - t0;
ok(cand0[0]?.text === "牆底部高程" && cand0[0].count === 3, `cụm nhiều lần nhất đứng đầu: ${show(cand0[0])}`);
ok(scan.lines.some((l) => l.text === "鋁板厚") && !cand0.some((c) => c.text.includes("鋁板")), "chữ Big5 \\M+2BE54\\M+2AA4F được giải thành 鋁板 (đã có, không thành từ mới)");
ok(cand0.every((c) => /^\p{Script=Han}+$/u.test(c.text)), `chỉ có cụm chữ Hán: ${cand0.map((c) => `${c.text}×${c.count}`).join(", ")}`);
ok(scanMs < 100, `đối chiếu ${scan.lines.length} chuỗi trong ${scanMs.toFixed(2)} ms`);

// ---------- 3. Người dùng gõ nghĩa, bấm "Cập nhật hệ thống" ----------
const dir = mkdtempSync(join(tmpdir(), "cad-flow-"));
const P = { terms: join(dir, "cad-terms-tc.json"), dict: join(dir, "dict-tc-offline.json"), queue: join(dir, "cad-terms-queue.json") };
copyFileSync(PATHS.terms, P.terms);
copyFileSync(PATHS.dict, P.dict);
// Tách cụm 牆底部高程 thành 2 từ như người dùng sửa ở cột Chữ (nghĩa chỉ để kiểm thử, không phải dữ liệu thật)
const QUEUE = [
  { tc: "高程", pinyin: "gao1 cheng2", zhuyin: "", vi: "Cao độ (ca kiểm thử)", category: "ghi chú", context: "牆底部高程" },
  { tc: "牆底部", pinyin: "qiang2 di3 bu4", zhuyin: "", vi: "Chân tường (ca kiểm thử)", category: "ghi chú", context: "牆底部高程" },
  { tc: "結構膠", pinyin: "", zhuyin: "", vi: "ca kiểm thử trùng thuật ngữ chuẩn", category: "vật liệu", context: "" },
  { tc: "前須清潔", pinyin: "qian2 xu1", zhuyin: "", vi: "ca kiểm thử pinyin thiếu âm tiết", category: "ghi chú", context: "" },
];
const writeQueue = (items) => writeFileSync(P.queue, JSON.stringify({ format: "hsk16-cad-queue", version: 1, terms: items }, null, 2));
const ADD = fileURLToPath(new URL("./add-terms.mjs", import.meta.url));
const runAdd = (extra = []) => {
  const out = execFileSync(process.execPath, ["--no-warnings", ADD, "--queue", P.queue, "--terms", P.terms, "--dict", P.dict, ...extra], { encoding: "utf8" });
  const linesOut = out.trim().split("\n");
  return { res: JSON.parse(linesOut.at(-1)), extraLines: linesOut.length - 1 };
};
writeQueue(QUEUE);
t0 = performance.now();
const { res: r1, extraLines } = runAdd();
const addMs = performance.now() - t0;
ok(extraLines === 0, "add-terms.mjs chỉ in đúng 1 dòng JSON ra stdout (trợ lý đọc dòng này)");
ok(r1.ok && show(r1.added) === show(["高程", "牆底部"]) && r1.rebuilt, `thêm 2 từ: ${show(r1.added)}, build lại: ${r1.rebuilt}`);
ok(r1.skipped.length === 1 && r1.skipped[0].tc === "結構膠", `từ trùng thuật ngữ chuẩn bị bỏ qua: ${show(r1.skipped)}`);
ok(r1.rejected.length === 1 && r1.rejected[0].tc === "前須清潔", `từ pinyin lỗi bị giữ lại: ${show(r1.rejected)}`);
ok(addMs < 3000, `add-terms.mjs chạy ${addMs.toFixed(0)} ms (gồm khởi động node)`);
const q1 = JSON.parse(readFileSync(P.queue, "utf8"));
ok(q1.terms.length === 1 && q1.terms[0].tc === "前須清潔" && q1.terms[0].error, "hàng chờ chỉ còn từ lỗi, kèm lý do để sửa");

// File nguồn: giữ nguyên các dòng cũ, thêm 2 dòng mới đúng định dạng 1 thuật ngữ / dòng
const before = readFileSync(PATHS.terms, "utf8");
const after = readFileSync(P.terms, "utf8");
const oldBody = before.slice(0, before.lastIndexOf(" }") + 2);
ok(after.startsWith(oldBody), "cad-terms-tc.json: các dòng cũ giữ nguyên từng byte");
const newLines = after.slice(oldBody.length).split("\n").filter((l) => l.includes('"tc"'));
ok(newLines.length === 2 && newLines.every((l) => /^ {4}\{ "tc": .*"confidence": "user".*\},?$/.test(l)), `thêm đúng 2 dòng: ${newLines.map((l) => l.trim().slice(0, 70)).join(" / ")}`);
const terms1 = JSON.parse(after).terms;
ok(checkTerms(terms1, { pinyinPro }).errors.length === 0, "file nguồn sau khi thêm vẫn qua phép kiểm của build-dict");

// ---------- 4. Nạp lại từ điển: tra ra nghĩa ngay ----------
t0 = performance.now();
const dict1 = loadDict(P.dict);
const reloadMs = performance.now() - t0;
const h = lookup(dict1, "高程")?.[0];
ok(h?.vi === "Cao độ (ca kiểm thử)" && h.p === "gāo chéng" && h.z === "ㄍㄠ ㄔㄥˊ" && h.user, `tra 高程: ${show(h)}`);
ok(lookup(dict1, "牆底部")?.[0].z === "ㄑㄧㄤˊ ㄉㄧˇ ㄅㄨˋ", "tra 牆底部: zhuyin sinh từ pinyin gõ số");
const seg = segment(dict1, "牆底部高程+536.5").map((s) => (s.hit ? `${s.text}=${s.hit[0].vi}` : `[${s.text}]`)).join(" | ");
ok(seg === "牆底部=Chân tường (ca kiểm thử) | 高程=Cao độ (ca kiểm thử) | [+536.5]", `tách lại ghi chú: ${seg}`);
const cand1 = extractCandidates(dict1, scan.lines);
ok(!cand1.some((c) => c.text.includes("高程") || c.text.includes("牆底部")), `quét lại: 牆底部高程 không còn là từ mới (còn ${cand1.map((c) => c.text).join(", ")})`);
ok(reloadMs < 200, `nạp lại từ điển ${dict1.count} mục trong ${reloadMs.toFixed(1)} ms`);
ok(lookup(dict1, "鋁板")?.[0].vi === lookup(dict0, "鋁板")?.[0].vi, "thuật ngữ chuẩn 鋁板 giữ nguyên nghĩa");

// Đối chứng: từ điển cũ (chưa nạp lại) vẫn coi 牆底部高程 là từ mới
ok(scanRuns(dict0, "牆底部高程").length === 1, "đối chứng: với từ điển cũ, 牆底部高程 vẫn là từ mới");

// ---------- 5. Chạy lại cùng hàng chờ: không nhân đôi; sửa nghĩa từ tự thêm ----------
writeQueue([QUEUE[0]]);
const { res: r2 } = runAdd();
ok(r2.ok && r2.unchanged[0] === "高程" && !r2.rebuilt, "lưu lại y hệt: không thêm, không build lại");
writeQueue([{ ...QUEUE[0], vi: "Cao độ, cao trình (ca kiểm thử)" }]);
const { res: r3 } = runAdd();
const terms3 = JSON.parse(readFileSync(P.terms, "utf8")).terms;
ok(r3.updated[0] === "高程" && terms3.filter((t) => t.tc === "高程").length === 1 && loadDict(P.dict).map.get("高程")[0].vi.startsWith("Cao độ, cao trình"), "sửa nghĩa từ tự thêm: cập nhật tại chỗ, vẫn 1 dòng");
ok(!existsSync(P.queue), "hàng chờ trống thì xóa file");

// ---------- 6. Máy Windows chỉ chép thư mục tools/cad-assistant (không có src/data/bothu.json) ----------
writeQueue([{ tc: "底部", pinyin: "di3 bu4", vi: "Đáy, chân (ca kiểm thử)", category: "ghi chú" }]);
const { res: r4 } = runAdd(["--bothu", join(dir, "khong-co.json")]);
const d4 = loadDict(P.dict);
ok(r4.ok && r4.rebuilt && d4.count === dict1.count + 1 && lookup(d4, "高")?.[0].vi === "cao", `không có bothu.json: lấy bộ thủ từ từ điển cũ (${d4.count} mục, 高 vẫn tra được)`);

// ---------- 7. File dữ liệu thật không bị đụng tới ----------
rmSync(dir, { recursive: true, force: true });
ok([PATHS.terms, PATHS.dict].map(hash).every((x, k) => x === realHashes[k]), "cad-terms-tc.json và dict-tc-offline.json thật không đổi");

console.log(fails ? `\n${fails} phép kiểm TRƯỢT` : "\nTất cả phép kiểm đạt.");
process.exit(fails ? 1 : 0);
