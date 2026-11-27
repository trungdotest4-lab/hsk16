// Sinh src/data/bothu.json từ scripts/bothu/radicals.json (trích từ PDF) + scripts/bothu/fixes.json.
// Dùng: node --no-warnings scripts/bothu/build.mjs   (tự chạy phép kiểm check.mjs, lỗi thì không ghi file)
import { readFileSync, writeFileSync } from "node:fs";
import { check } from "./check.mjs";

const here = (p) => new URL(p, import.meta.url);
const rads = JSON.parse(readFileSync(here("./radicals.json"), "utf8"));
const fixes = JSON.parse(readFileSync(here("./fixes.json"), "utf8"));

let applied = 0;
for (const [kx, words] of Object.entries(fixes)) {
  if (kx.startsWith("_")) continue;
  const r = rads.find((x) => x.kx === Number(kx));
  for (const [word, patch] of Object.entries(words)) {
    const e = r.examples.find((x) => x.word === word);
    if (!e) throw new Error(`fixes.json: không thấy ${word} ở bộ #${kx}`);
    const fields = { ...patch };
    delete fields.why; // "why" chỉ là ghi chú lý do sửa
    Object.assign(e, fields);
    applied++;
  }
}

const errs = check(rads);
if (errs.length) {
  console.error(errs.join("\n"));
  process.exit(1);
}
writeFileSync(here("../../src/data/bothu.json"), JSON.stringify(rads));
console.log(`Đã áp ${applied} chỗ sửa, ghi ${rads.length} bộ thủ vào src/data/bothu.json`);
