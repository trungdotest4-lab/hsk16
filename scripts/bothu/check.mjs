// Kiểm tra dữ liệu 214 bộ thủ theo "Quy tắc nội dung" trong docs/bo-thu-214.md.
// Dùng: node --no-warnings scripts/bothu/check.mjs [đường dẫn json]
// Có ca đối chứng: một bản ghi cố ý sai phải bị bắt, nếu không phép kiểm hỏng.
import { readFileSync } from "node:fs";
import { pinyin } from "pinyin-pro";

const FILE = process.argv[2] ?? new URL("./radicals.json", import.meta.url);
const STAGE1 = "人 刀 力 口 土 大 女 子 宀 寸 小 山 工 巾 广 心 戈 手 攴 日 月 木 欠 水 火 田 疒 目 石 示 禾 穴 立 竹 米 糸 肉 艸 衣 言 貝 走 足 車 辵 金 門 阜 雨 食".split(" ");
const STAGE_SIZE = { 1: 50, 2: 55, 3: 55, 4: 54 };
const REQUIRED = ["kx", "glyph", "strokes", "han_viet", "meaning", "short_meaning", "radical_pinyin", "radical_zhuyin", "mnemonic", "examples", "stage"];
// Chữ giản thể hay gặp không được xuất hiện trong ví dụ (phải là phồn thể)
const SIMPLIFIED = "们这个说时间书车门电话汉语学习东长发会来见风马鸟鱼钱银铁钢机关开头问题请谢让认识读写语买卖贵对错难过还进远运动场国图团园员听乐农节";
// Từ có cách đọc Đài Loan hoặc đa âm mà pinyin-pro (chuẩn đại lục) tra sai: đã duyệt tay
const TW_READING = new Set(["垃圾", "車站", "推車", "騎車", "鑰匙", "鑰匙圈", "備用鑰匙", "組長", "流血", "抽血", "龜裂"]);
const NFKC = (n) => String.fromCodePoint(0x2eff + n).normalize("NFKC");

export function check(rads) {
  const errs = [];
  if (rads.length !== 214) errs.push(`có ${rads.length} bộ, cần 214`);
  const kxs = new Set(rads.map((r) => r.kx));
  for (let n = 1; n <= 214; n++) if (!kxs.has(n)) errs.push(`thiếu Khang Hy #${n}`);
  if (kxs.size !== rads.length) errs.push("trùng số Khang Hy");
  for (const r of rads) {
    const tag = `#${r.kx} ${r.glyph}`;
    for (const f of REQUIRED) if (r[f] === undefined || r[f] === null || r[f] === "") errs.push(`${tag}: thiếu ${f}`);
    if (NFKC(r.kx) !== r.glyph) errs.push(`${tag}: NFKC(Kangxi #${r.kx}) = ${NFKC(r.kx)} khác chữ bộ`);
    if (!Array.isArray(r.examples) || r.examples.length !== 3) errs.push(`${tag}: cần đúng 3 ví dụ`);
    for (const e of r.examples ?? []) {
      for (const f of ["word", "pinyin", "zhuyin", "vi", "chiet_tu"]) if (!e[f]) errs.push(`${tag} ${e.word}: thiếu ${f}`);
      const simp = [...e.word].filter((c) => SIMPLIFIED.includes(c));
      if (simp.length) errs.push(`${tag} ${e.word}: có chữ giản thể ${simp.join("")}`);
      // pinyin: so chữ cái (bỏ dấu, bỏ khoảng trắng) với pinyin-pro, chấp nhận khác thanh (Đài Loan đọc khác)
      const plain = (s) => s.normalize("NFC").replace(/[ǖǘǚǜü]/g, "v").normalize("NFD").replace(/[̀-ͯ\s'’]/g, "").toLowerCase().replace(/ü/g, "v");
      const ref = pinyin(e.word, { toneType: "none", type: "array", v: true }).join("");
      if (/^\p{Script=Han}+$/u.test(e.word) && plain(e.pinyin) !== ref.toLowerCase() && !TW_READING.has(e.word))
        errs.push(`${tag} ${e.word}: pinyin "${e.pinyin}" khác tham chiếu "${ref}"`);
    }
  }
  for (const [st, n] of Object.entries(STAGE_SIZE)) {
    const c = rads.filter((r) => r.stage === Number(st)).length;
    if (c !== n) errs.push(`giai đoạn ${st} có ${c} bộ, cần ${n}`);
  }
  const s1 = rads.filter((r) => r.stage === 1).map((r) => r.glyph);
  const miss = STAGE1.filter((g) => !s1.includes(g));
  if (miss.length) errs.push(`giai đoạn 1 thiếu: ${miss.join(" ")}`);
  return errs;
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const rads = JSON.parse(readFileSync(FILE, "utf8"));
  // Ca đối chứng: sửa sai một bản ghi, phép kiểm phải bắt được
  const bad = structuredClone(rads);
  bad[0].kx = 999;
  bad[1].examples = bad[1].examples.slice(0, 2);
  bad[2].examples[0].word = "们们";
  if (check(bad).length < 3) { console.error("LỖI: phép kiểm không bắt được ca đối chứng"); process.exit(1); }
  const errs = check(rads);
  console.log(errs.length ? errs.join("\n") : "Không có lỗi.");
  console.log(`Kiểm ${rads.length} bộ, ${rads.reduce((s, r) => s + r.examples.length, 0)} ví dụ, ${errs.length} lỗi.`);
  process.exit(errs.length ? 1 : 0);
}
