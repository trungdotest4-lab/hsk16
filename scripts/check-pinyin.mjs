// Đối chiếu pinyin gõ tay của câu ví dụ với pinyin-pro.
// Dùng:  node --no-warnings scripts/check-pinyin.mjs           (kiểm toàn bộ ngữ pháp HSK1-6)
// Quy ước khi so:
// - So từng âm tiết theo chữ Hán. Câu có chữ số Ả Rập thì bỏ qua (cách đọc số do người viết).
// - Âm tiết ghi khinh thanh (không dấu) luôn được chấp nhận, vì pinyin-pro không biết khinh thanh.
// - Lệch chữ cái hoặc lệch thanh (cả hai bên đều có dấu) thì báo.
// Ca đối chứng 我爱你 / Wǒ ái nǐ bắt buộc phải bị bắt, nếu không thì phép kiểm hỏng.
import { pinyin } from "pinyin-pro";

const TONES = { ā: 1, á: 2, ǎ: 3, à: 4, ē: 1, é: 2, ě: 3, è: 4, ī: 1, í: 2, ǐ: 3, ì: 4, ō: 1, ó: 2, ǒ: 3, ò: 4, ū: 1, ú: 2, ǔ: 3, ù: 4, ǖ: 1, ǘ: 2, ǚ: 3, ǜ: 4 };
const BASE = { ā: "a", á: "a", ǎ: "a", à: "a", ē: "e", é: "e", ě: "e", è: "e", ī: "i", í: "i", ǐ: "i", ì: "i", ō: "o", ó: "o", ǒ: "o", ò: "o", ū: "u", ú: "u", ǔ: "u", ù: "u", ǖ: "ü", ǘ: "ü", ǚ: "ü", ǜ: "ü" };

// Cách đọc song song đều chuẩn (không dấu): chấp nhận cả hai
const ALT = { 谁: ["shei", "shui"] };

// Chữ đa âm mà pinyin-pro hay đoán sai theo ngữ cảnh: chấp nhận đúng các cách đọc liệt kê
// (có dấu thanh). Chữ không nằm trong bảng vẫn phải khớp tham chiếu như cũ.
const POLY = {
  地: ["dì", "de"], 得: ["dé", "de", "děi"], 着: ["zhe", "zháo", "zhuó"], 了: ["le", "liǎo"],
  还: ["hái", "huán"], 长: ["cháng", "zhǎng"], 只: ["zhǐ", "zhī"], 教: ["jiāo", "jiào"],
  空: ["kōng", "kòng"], 发: ["fā", "fà"], 倒: ["dǎo", "dào"], 一: ["yī", "yí", "yì"],
  参: ["cān", "shēn"], 中: ["zhōng", "zhòng"], 好: ["hǎo", "hào", "hāo"], 为: ["wèi", "wéi"],
  喂: ["wèi", "wéi"], 校: ["xiào", "jiào"], 学: ["xué"], 种: ["zhǒng", "zhòng"], 重: ["zhòng", "chóng"],
};

// Câu đã duyệt tay, lệch tham chiếu có chủ đích (lý do ghi bên cạnh)
const ACCEPT = new Set([
  "喂，你好！", // nghe điện thoại đọc wéi
  "我把钱还给哥哥了。", // 还 = trả lại, đọc huán
  "他高高兴兴地告诉我，他考上大学了。", // 地 trợ từ, đọc de
  "床上睡着一个男人。", // 着 trợ từ trạng thái, đọc zhe
  "邻居吵架，很闹，我睡不着。", // 睡不着 đọc zháo
  "幸亏车来了，不然我们都得迟到。", // 得 = phải, đọc děi
  "法官为这个孩子的诚实所感动。", // 为…所 đọc wéi
  "甲：坐地铁比较快。乙：那倒也是。", // 倒 phó từ, đọc dào
  "学校正在建新食堂。", // pinyin-pro ghép nhầm 校正; 学校 đọc xuéxiào
  "他放着好好的工作不做，非要去外面闯。", // 好好的 khẩu ngữ đọc hǎohāo
  "她是一个好学生。", // pinyin-pro ghép nhầm 好学 (hàoxué)
  // HSK3 (ví dụ từ vựng): pinyin-pro tra sai theo ngữ cảnh
  "这次会议有两百多人参加。", // 参加 cānjiā
  "天慢慢地黑了。", "考试前要好好地复习。", "我们热情地欢迎客人。", // 地 trợ từ đọc de
  "下个月我要离开一段时间，你好好照顾自己。", // 好好 hǎohāo
  "为了学好汉语，他每天都看中文电视。", // 中文 Zhōngwén
  "他长得像他爸爸。", "他跟爸爸长得一样。", // 长得 zhǎng de
  "我住在三层，三零六号。", // số phòng đọc từng chữ số
]);

const toneOf = (s) => { for (const c of s) if (TONES[c]) return TONES[c]; return 0; };
const plain = (s) => [...s].map((c) => BASE[c] ?? c).join("");
const isHan = (c) => /\p{Script=Han}/u.test(c);

export function checkSentence(h, p) {
  if (/[0-9]/.test(h) || ACCEPT.has(h)) return null;
  const hanChars = [...h].filter(isHan);
  const ref = pinyin(hanChars.join(""), { type: "array", toneSandhi: true });
  const mine = p.normalize("NFC").toLowerCase().replace(/[^a-zāáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜü]/g, "");
  const minePlain = plain(mine);
  let pos = 0;
  const problems = [];
  for (let i = 0; i < ref.length; i++) {
    const r = ref[i];
    const rPlain = plain(r).replace(/v/g, "ü");
    // 儿 hoá (nǎr, zhèr...) không có âm tiết riêng trong pinyin gõ tay
    if (hanChars[i] === "儿" && minePlain.slice(pos, pos + 2) !== "er") { continue; }
    const alt = ALT[hanChars[i]]?.find((a) => minePlain.startsWith(a, pos));
    if (alt) { pos += alt.length; continue; }
    // chữ đa âm: khớp một trong các cách đọc hợp lệ (đúng cả thanh, hoặc gõ khinh thanh)
    const poly = POLY[hanChars[i]]?.find((v) => {
      const vp = plain(v);
      if (!minePlain.startsWith(vp, pos)) return false;
      const t = toneOf(mine.slice(pos, pos + vp.length));
      return t === 0 || t === toneOf(v);
    });
    if (poly) {
      pos += plain(poly).length;
      if (minePlain[pos] === "r" && hanChars[i + 1] === "儿") pos += 1;
      continue;
    }
    if (!minePlain.startsWith(rPlain, pos)) {
      return [`lệch ở chữ ${hanChars[i]}: cần "${r}", pinyin gõ "${mine.slice(pos, pos + 8)}..."`];
    }
    const mySyl = mine.slice(pos, pos + rPlain.length);
    const mt = toneOf(mySyl), rt = toneOf(r);
    if (mt !== 0 && rt !== 0 && mt !== rt) problems.push(`thanh chữ ${hanChars[i]}: gõ ${mySyl}, tham chiếu ${r}`);
    pos += rPlain.length;
    if (minePlain[pos] === "r" && hanChars[i + 1] === "儿") pos += 1; // erhua: nǎr
  }
  if (pos !== minePlain.length) problems.push(`thừa "${mine.slice(pos)}"`);
  return problems.length ? problems : null;
}

// Ca đối chứng
const CONTROLS = [
  ["我爱你。", "Wǒ ái nǐ."],
  ["妹妹开心地笑了。", "Mèimei kāixīn dí xiào le."], // chữ đa âm đọc sai vẫn phải bị bắt
  ["春天来了，小树新长出了叶子。", "Chūntiān lái le, xiǎo shù xīn chǎngchūle yèzi."],
];
for (const [h, p] of CONTROLS) {
  if (!checkSentence(h, p)) {
    console.error(`LỖI: phép kiểm pinyin không bắt được ca đối chứng ${h} / ${p}`);
    process.exit(1);
  }
}

if (import.meta.url === `file://${process.argv[1]}`) {
  let total = 0, bad = 0, skipped = 0;
  for (let n = 1; n <= 6; n++) {
    let mod;
    try { mod = await import(`../src/data/grammar/hsk${n}.ts`); } catch { continue; }
    const points = mod[`HSK${n}`];
    for (const pt of points) for (const e of pt.ex) {
      total++;
      if (/[0-9]/.test(e.h)) { skipped++; continue; }
      const r = checkSentence(e.h, e.p);
      if (r) { bad++; console.log(`[HSK${n} ${pt.id}] ${e.h} | ${e.p}\n   - ${r.join("\n   - ")}`); }
    }
  }
  // Câu ví dụ từ vựng: scripts/ex-hskN.json
  const { readFileSync, existsSync } = await import("node:fs");
  for (let n = 1; n <= 6; n++) {
    const f = new URL(`./ex-hsk${n}.json`, import.meta.url);
    if (!existsSync(f)) continue;
    for (const [w, e] of Object.entries(JSON.parse(readFileSync(f, "utf8")))) {
      total++;
      if (!e.h.includes(w)) { bad++; console.log(`[ví dụ HSK${n}] ${w}: câu không chứa từ "${w}"`); continue; }
      if (/[0-9]/.test(e.h)) { skipped++; continue; }
      const r = checkSentence(e.h, e.p);
      if (r) { bad++; console.log(`[ví dụ HSK${n} ${w}] ${e.h} | ${e.p}\n   - ${r.join("\n   - ")}`); }
    }
  }
  console.log(`Đã kiểm ${total} câu, ${bad} câu cần xem lại, ${skipped} câu có chữ số (bỏ qua).`);
}
