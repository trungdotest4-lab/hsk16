// Kiểm tốc độ và độ chính xác tra cứu dict-tc-offline.json.
// Dùng (từ gốc repo): node --no-warnings tools/cad-assistant/test-lookup.mjs
// Mỗi nhóm kiểm có ca đối chứng chắc chắn trượt; nếu ca đối chứng lại "đạt" thì chính phép kiểm hỏng.
import { readFileSync } from "node:fs";
import { performance } from "node:perf_hooks";
import { loadDict, lookup, segment } from "./lib/lookup.mjs";
import { pinyinToZhuyin, splitJoined } from "./lib/zhuyin.mjs";

const TERMS = JSON.parse(readFileSync(new URL("./data/cad-terms-tc.json", import.meta.url), "utf8")).terms;
const BOTHU_RAW = readFileSync(new URL("../../src/data/bothu.json", import.meta.url), "utf8");
const BOTHU = JSON.parse(BOTHU_RAW);

let fails = 0;
const ok = (cond, msg) => { console.log(`${cond ? "ĐẠT " : "TRƯỢT"}  ${msg}`); if (!cond) fails++; };

// 1. Nạp từ điển
let t0 = performance.now();
const dict = loadDict();
const loadMs = performance.now() - t0;
ok(dict.map.size === dict.count, `nạp ${dict.map.size} mục trong ${loadMs.toFixed(1)} ms`);

// 2. Ca có trong từ điển: 鋁板
const HIT = "鋁板";
const hit = lookup(dict, HIT);
const expectHit = (h, vi) => !!h && h[0].src === "cad" && h[0].vi === vi && h[0].p === "lǚ bǎn" && h[0].z === "ㄌㄩˇ ㄅㄢˇ";
ok(expectHit(hit, "Tấm nhôm, nhôm tấm"), `có: ${HIT} → ${hit?.[0].vi} | ${hit?.[0].p} | ${hit?.[0].z}`);
ok(!expectHit(hit, "Tấm thép"), "đối chứng: kỳ vọng sai nghĩa (Tấm thép) phải trượt");

// 3. Ca không có trong từ điển: 電腦 (đã kiểm: không xuất hiện ở cả hai file nguồn)
const MISS = "電腦";
ok(!BOTHU_RAW.includes(MISS) && !TERMS.some((t) => t.tc.includes(MISS)), `${MISS} không có trong file nguồn`);
ok(lookup(dict, MISS) === null, `không có: ${MISS} → null`);
ok(lookup({ ...dict, map: new Map([...dict.map].filter(([k]) => k !== HIT)) }, HIT) === null,
  `đối chứng: bỏ ${HIT} khỏi từ điển thì phải tra ra null`);

// 4. Độ chính xác toàn bộ: mọi thuật ngữ CAD và mọi từ ví dụ bộ thủ hợp lệ đều tra ra đúng
const cadBad = TERMS.filter((t) => {
  const h = lookup(dict, t.tc)?.[0];
  return !h || h.src !== "cad" || h.vi !== t.vi || h.p !== t.pinyin || h.z !== t.zhuyin;
});
ok(cadBad.length === 0, `${TERMS.length - cadBad.length}/${TERMS.length} thuật ngữ CAD tra đúng nghĩa, pinyin, zhuyin` + (cadBad.length ? `; sai: ${cadBad.map((t) => t.tc).join(" ")}` : ""));
const exs = BOTHU.flatMap((r) => r.examples).filter((e) => /^\p{Script=Han}+$/u.test(e.word));
const exBad = exs.filter((e) => !lookup(dict, e.word)?.some((h) => h.src === "bothu" && h.vi === e.vi));
ok(exBad.length === 0, `${exs.length - exBad.length}/${exs.length} từ ví dụ bộ thủ tra đúng`);
const checkTerms = TERMS.filter((t) => t.confidence === "check");
ok(checkTerms.every((t) => lookup(dict, t.tc)[0].check === true), `${checkTerms.length} từ "cần kiểm" vẫn mang cờ check trong từ điển`);

// 5. Chuẩn hóa đầu vào: dấu cách thừa, ký tự toàn khoảng
ok(lookup(dict, "  鋁板 ")?.[0].vi === hit[0].vi, "bỏ khoảng trắng thừa khi tra");

// 6. Tách 1 dòng ghi chú bản vẽ (khớp dài nhất)
const NOTE = "鋁板厚度３ｍｍ，氟碳烤漆";
const seg = segment(dict, NOTE).map((s) => (s.hit ? s.text : `[${s.text}]`)).join(" | ");
ok(seg === "鋁板 | 厚度 | [3mm,] | 氟碳烤漆", `tách "${NOTE}" → ${seg}`);
const seg2 = segment(dict, "電腦鋁板").map((s) => (s.hit ? s.text : `[${s.text}]`)).join(" | ");
ok(seg2 === "[電] | [腦] | 鋁板", `chữ không có được đánh dấu riêng: ${seg2}`);
ok(seg !== "鋁 | 板 | 厚度 | [3mm,] | 氟碳烤漆", "đối chứng: không được tách vụn 鋁板 thành 2 chữ");

// 7. Tốc độ
const words = [...TERMS.map((t) => t.tc), MISS, "量子", "鋁門窗", "不存在的詞"];
const N = 200_000;
t0 = performance.now();
let found = 0;
for (let i = 0; i < N; i++) if (lookup(dict, words[i % words.length])) found++;
const perLookupUs = ((performance.now() - t0) * 1000) / N;
ok(perLookupUs < 50, `tra từ: ${perLookupUs.toFixed(2)} µs/lần (${N} lần, ${found} lần có kết quả)`);
const M = 20_000;
t0 = performance.now();
for (let i = 0; i < M; i++) segment(dict, NOTE);
const perSegUs = ((performance.now() - t0) * 1000) / M;
ok(perSegUs < 500, `tách dòng ghi chú: ${perSegUs.toFixed(2)} µs/dòng (${M} lần)`);

// 8. Bộ chuyển pinyin → zhuyin (sinh zhuyin cho thuật ngữ CAD), đối chiếu với zhuyin độc lập của bothu.json
// (sinh bằng pypinyin). Pinyin bothu viết liền nên vài từ tách âm tiết mơ hồ (gérè → ger+e): chấp nhận ≤ 1% lệch.
const zyCheck = (list) => list.filter((e) => {
  const sy = splitJoined(e.pinyin, [...e.word].length);
  return sy && pinyinToZhuyin(sy.join(" ")) === e.zhuyin;
}).length;
const zyOk = zyCheck(exs);
ok(zyOk / exs.length >= 0.99, `zhuyin sinh từ pinyin khớp bothu.json: ${zyOk}/${exs.length}`);
const tampered = exs.map((e) => ({ ...e, zhuyin: e.zhuyin.replace(/ˇ/g, "ˋ") }));
ok(zyCheck(tampered) / exs.length < 0.99, "đối chứng: zhuyin bị đổi thanh 3→4 phải bị phát hiện");

console.log(fails ? `\n${fails} phép kiểm TRƯỢT` : "\nTất cả phép kiểm đạt.");
process.exit(fails ? 1 : 0);
