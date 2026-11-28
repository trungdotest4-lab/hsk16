// Kiểm hàm làm sạch chữ cd:clean trong cad-dich.lsp mà không cần AutoCAD:
// một trình thông dịch AutoLISP tối giản (chỉ đủ hàm mà cd:clean dùng) nạp đúng mã trong file .lsp và chạy.
// Phần gọi AutoCAD/Windows (ssget, ADODB, htmlfile, WMI, startapp) KHÔNG được kiểm ở đây: phải thử trên AutoCAD thật.
// Dùng (từ gốc repo): node tools/cad-assistant/test-lsp.mjs
import { readFileSync } from "node:fs";

const SRC = readFileSync(new URL("./cad-dich.lsp", import.meta.url), "utf8");

// ---------- Trình thông dịch tối giản ----------
const T = Symbol("T");
const cons = (car, cdr) => ({ car, cdr });
const fromArr = (a) => a.reduceRight((acc, x) => cons(x, acc), null);
const toArr = (l) => { const a = []; for (; l; l = l.cdr) a.push(l.car); return a; };
const sym = (name) => ({ sym: name.toUpperCase() });
const isSym = (x, n) => x && typeof x === "object" && "sym" in x && (!n || x.sym === n);

function parse(src) {
  let i = 0;
  const forms = [];
  const ws = () => {
    for (;;) {
      while (i < src.length && /\s/.test(src[i])) i++;
      if (src[i] === ";") { while (i < src.length && src[i] !== "\n") i++; continue; }
      return;
    }
  };
  const read = () => {
    ws();
    const ch = src[i];
    if (ch === "(") {
      i++;
      const items = [];
      for (;;) { ws(); if (src[i] === ")") { i++; return fromArr(items); } if (i >= src.length) throw new Error("thiếu dấu )"); items.push(read()); }
    }
    if (ch === ")") throw new Error(`dư dấu ) ở vị trí ${i}`);
    if (ch === "'") { i++; return fromArr([sym("quote"), read()]); }
    if (ch === '"') {
      i++;
      let s = "";
      while (src[i] !== '"') {
        if (i >= src.length) throw new Error("chuỗi không đóng");
        if (src[i] === "\\") {
          const e = src[++i];
          if (/[0-7]/.test(e)) { s += String.fromCharCode(parseInt(src.slice(i, i + 3), 8)); i += 3; continue; }
          s += { n: "\n", r: "\r", t: "\t", e: "\x1b" }[e] ?? e; i++;
        } else s += src[i++];
      }
      i++;
      return s;
    }
    const m = /^[^\s()';"]+/.exec(src.slice(i));
    i += m[0].length;
    return /^-?\d+$/.test(m[0]) ? parseInt(m[0], 10) : /^-?\d*\.\d+$/.test(m[0]) ? parseFloat(m[0]) : sym(m[0]);
  };
  for (ws(); i < src.length; ws()) forms.push(read());
  return forms;
}

const truthy = (x) => x !== null && x !== undefined;
const bool = (b) => (b ? T : null);
const cmpAll = (f) => (...a) => bool(a.slice(1).every((x, k) => f(a[k], x)));
const BUILTINS = {
  CAR: (l) => l?.car ?? null, CDR: (l) => l?.cdr ?? null,
  CADR: (l) => l?.cdr?.car ?? null, CDDR: (l) => l?.cdr?.cdr ?? null, CDDDR: (l) => l?.cdr?.cdr?.cdr ?? null,
  CONS: cons, LIST: (...a) => fromArr(a), REVERSE: (l) => fromArr(toArr(l).reverse()),
  MEMBER: (x, l) => { for (; l; l = l.cdr) if (l.car === x) return l; return null; },
  "=": cmpAll((a, b) => a === b), "/=": (a, b) => bool(a !== b),
  "<": cmpAll((a, b) => a < b), ">": cmpAll((a, b) => a > b),
  "<=": cmpAll((a, b) => a <= b), ">=": cmpAll((a, b) => a >= b),
  "+": (...a) => a.reduce((x, y) => x + y, 0), "*": (...a) => a.reduce((x, y) => x * y, 1),
  "-": (a, ...b) => (b.length ? b.reduce((x, y) => x - y, a) : -a), "1+": (a) => a + 1,
  NOT: (x) => bool(!truthy(x)), NULL: (x) => bool(!truthy(x)),
  "VL-STRING->LIST": (s) => fromArr([...s].map((c) => c.codePointAt(0))),
  "VL-LIST->STRING": (l) => String.fromCodePoint(...toArr(l)),
  "VL-STRING-TRIM": (chars, s) => { const set = new Set(chars); const a = [...s]; let b = 0, e = a.length; while (b < e && set.has(a[b])) b++; while (e > b && set.has(a[e - 1])) e--; return a.slice(b, e).join(""); },
};

const fns = {};
function evaluate(x, env) {
  if (typeof x === "number" || typeof x === "string" || x === null) return x;
  if (isSym(x)) {
    if (x.sym === "NIL") return null;
    if (x.sym === "T") return T;
    for (let e = env; e; e = e.parent) if (e.vars.has(x.sym)) return e.vars.get(x.sym);
    return null; // AutoLISP: biến chưa gán = nil
  }
  const [head, ...args] = toArr(x);
  const op = head.sym;
  const setVar = (name, v) => { let e = env; while (e && !e.vars.has(name)) e = e.parent; (e ?? env).vars.set(name, v); };
  switch (op) {
    case "QUOTE": return args[0];
    case "SETQ": { let v = null; for (let k = 0; k < args.length; k += 2) { v = evaluate(args[k + 1], env); setVar(args[k].sym, v); } return v; }
    case "IF": return truthy(evaluate(args[0], env)) ? evaluate(args[1], env) : args[2] !== undefined ? evaluate(args[2], env) : null;
    case "AND": { for (const a of args) if (!truthy(evaluate(a, env))) return null; return T; }
    case "OR": { for (const a of args) if (truthy(evaluate(a, env))) return T; return null; }
    case "PROGN": { let v = null; for (const a of args) v = evaluate(a, env); return v; }
    case "WHILE": { let v = null; while (truthy(evaluate(args[0], env))) for (const a of args.slice(1)) v = evaluate(a, env); return v; }
    case "COND": {
      for (const clause of args) {
        const [test, ...body] = toArr(clause);
        const v = evaluate(test, env);
        if (truthy(v)) { let r = v; for (const b of body) r = evaluate(b, env); return r; }
      }
      return null;
    }
    case "DEFUN": {
      const params = toArr(args[1]).map((p) => p.sym);
      const slash = params.indexOf("/");
      fns[args[0].sym] = { params: slash < 0 ? params : params.slice(0, slash), locals: slash < 0 ? [] : params.slice(slash + 1), body: args.slice(2) };
      return args[0];
    }
  }
  const vals = args.map((a) => evaluate(a, env));
  if (BUILTINS[op]) return BUILTINS[op](...vals);
  if (fns[op]) return call(op, vals);
  throw new Error(`hàm chưa hỗ trợ trong trình thông dịch kiểm thử: ${op}`);
}
function call(name, vals) {
  const f = fns[name];
  const env = { vars: new Map(), parent: null };
  f.params.forEach((p, k) => env.vars.set(p, vals[k] ?? null));
  f.locals.forEach((p) => env.vars.set(p, null));
  let v = null;
  for (const b of f.body) v = evaluate(b, env);
  return v;
}

// ---------- Kiểm ----------
let fails = 0;
const ok = (cond, msg) => { console.log(`${cond ? "ĐẠT " : "TRƯỢT"}  ${msg}`); if (!cond) fails++; };

ok(/^[\x00-\x7f]*$/.test(SRC), "cad-dich.lsp chỉ có ký tự ASCII");
let forms = [];
try { forms = parse(SRC); ok(true, `ngoặc cân bằng, ${forms.length} biểu thức cấp ngoài`); }
catch (e) { ok(false, `cú pháp: ${e.message}`); }
for (const f of forms) if (isSym(f?.car, "DEFUN")) evaluate(f, null);
ok(["CD:CLEAN", "CD:HEX4", "CD:HEXVAL", "C:DC", "C:CADDICH"].every((n) => fns[n]), "có đủ hàm cd:clean, cd:hex4, c:DC, c:CADDICH");

// clean(s, mtext, uni, dbcs)
const clean = (s, mtext = true, uni = true, dbcs = false) => call("CD:CLEAN", [s, bool(mtext), bool(uni), bool(dbcs)]);
const show = (s) => JSON.stringify(s);
const CASES = [
  ["{\\fPMingLiU|b0|i0|c136|p34;鋁板厚度3mm}\\P{\\C1;氟碳烤漆}", true, true, "鋁板厚度3mm\r\n氟碳烤漆", "font PMingLiU, xuống dòng \\P, màu \\C1"],
  ["\\A1;\\H2.5x;\\W0.8;\\Q15;\\T1.1;不鏽鋼\\~髮絲紋", true, true, "不鏽鋼 髮絲紋", "\\A \\H \\W \\Q \\T, cách cứng \\~"],
  ["\\pxqc,i-3,l3;公差\\S+0.5^-0.5;mm", true, true, "公差+0.5/-0.5mm", "đoạn văn \\p, phân số xếp chồng \\S"],
  ["{\\c16711680;\\Lsilicone\\l} \\Ooverline\\o \\Kstrike\\k", true, true, "silicone overline strike", "màu RGB \\c, gạch chân/trên/ngang"],
  ["C:\\\\Temp \\{x\\}", true, true, "C:\\Temp {x}", "ký tự thật \\\\ \\{ \\}"],
  ["\\U+92C1\\U+677F", true, true, "鋁板", "\\U+XXXX → chữ (LISP Unicode)"],
  ["\\U+92C1\\U+677F", true, false, "\\U+92C1\\U+677F", "\\U+XXXX giữ nguyên khi LISP cũ"],
  ["\\M+2BBB2\\P", true, true, "\\M+2BBB2", "mã Big5 \\M+ giữ nguyên để ứng dụng giải mã"],
  ["%%c50 %%d %%p0.5 %%u鋁板%%u %%%", false, true, "Ø50 ° ±0.5 鋁板 %", "TEXT: %%c %%d %%p %%u %%%"],
  ["%%c50", false, false, "%%c50", "TEXT, LISP cũ: %%c giữ nguyên"],
  ["A\\B {x}", false, true, "A\\B {x}", "TEXT: dấu \\ và {} là chữ thật"],
  ["\\U+12", false, true, "\\U+12", "\\U+ thiếu chữ số hex: giữ nguyên"],
  ["  \\P\\P  ", true, true, "", "chỉ có mã và khoảng trắng → rỗng"],
];
for (const [inp, mtext, uni, want, label] of CASES) {
  const got = clean(inp, mtext, uni);
  ok(got === want, `${label}: ${show(inp)} → ${show(got)}`);
}

// LISP cũ trên Windows Big5: 許 = B3 5C, byte sau trùng mã dấu "\"
const XU = "\xb3\x5c";
ok(clean(XU + "\\P" + XU, true, false, true) === XU + "\r\n" + XU, "Big5 2 byte (許 = B3 5C) không bị cắt khi bật dbcs");

// Ca đối chứng: phép kiểm phải trượt khi kỳ vọng sai hoặc tắt xử lý
ok(clean(XU + "\\P", true, false, false) !== XU + "\r\n", "đối chứng: tắt dbcs thì 許 bị cắt hỏng (chứng tỏ ca Big5 có ý nghĩa)");
ok(clean(CASES[0][0], false, true) !== CASES[0][3], "đối chứng: coi MTEXT như TEXT thì mã định dạng còn nguyên");
ok(clean("\\U+92C1", true, true) !== "鋁板", "đối chứng: kỳ vọng sai phải trượt");

console.log(fails ? `\n${fails} phép kiểm TRƯỢT` : "\nTất cả phép kiểm đạt.");
process.exit(fails ? 1 : 0);
