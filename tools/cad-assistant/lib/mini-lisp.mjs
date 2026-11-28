// Trình thông dịch AutoLISP tối giản để kiểm các hàm thuần trong cad-dich.lsp trên máy không có AutoCAD.
// Chỉ có đủ hàm mà cd:clean, cd:han-only, cd:group, cd:scan-lines, cd:raw, cd:ent-text dùng.
// Phần gọi AutoCAD/Windows (ssget, entget, ADODB, htmlfile, WMI, startapp) không chạy được ở đây.

export const T = Symbol("T");
export const cons = (car, cdr) => ({ car, cdr });
export const fromArr = (a) => a.reduceRight((acc, x) => cons(x, acc), null);
export const toArr = (l) => { const a = []; for (; l; l = l.cdr) a.push(l.car); return a; };
const sym = (name) => ({ sym: name.toUpperCase() });
export const isSym = (x, n) => !!x && typeof x === "object" && "sym" in x && (!n || x.sym === n);
const isCons = (x) => !!x && typeof x === "object" && "car" in x;
export const truthy = (x) => x !== null && x !== undefined;
export const bool = (b) => (b ? T : null);

export function parse(src) {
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

// equal của AutoLISP: so giá trị, ký hiệu so theo tên, danh sách so từng phần tử
export function equal(a, b) {
  if (a === b) return true;
  if (isSym(a) && isSym(b)) return a.sym === b.sym;
  if (isCons(a) && isCons(b)) return equal(a.car, b.car) && equal(a.cdr, b.cdr);
  return false;
}
const typeOf = (x) => (x === null ? null : typeof x === "string" ? sym("STR") : Number.isInteger(x) ? sym("INT")
  : typeof x === "number" ? sym("REAL") : isCons(x) ? sym("LIST") : x === T || isSym(x) ? sym("SYM") : sym("USUBR"));

const cmpAll = (f) => (...a) => bool(a.slice(1).every((x, k) => f(a[k], x)));
const nth = (l, k) => { for (; l && k > 0; k--) l = l.cdr; return l; };
export const fns = {};

export const BUILTINS = {
  CAR: (l) => l?.car ?? null, CDR: (l) => l?.cdr ?? null,
  CADR: (l) => nth(l, 1)?.car ?? null, CADDR: (l) => nth(l, 2)?.car ?? null, CADDDR: (l) => nth(l, 3)?.car ?? null,
  CDDR: (l) => nth(l, 2), CDDDR: (l) => nth(l, 3), CDDDDR: (l) => nth(l, 4),
  CONS: cons, LIST: (...a) => fromArr(a), REVERSE: (l) => fromArr(toArr(l).reverse()),
  APPEND: (...ls) => fromArr(ls.flatMap(toArr)), LENGTH: (l) => toArr(l).length,
  MEMBER: (x, l) => { for (; l; l = l.cdr) if (equal(l.car, x)) return l; return null; },
  ASSOC: (k, l) => { for (; l; l = l.cdr) if (isCons(l.car) && equal(l.car.car, k)) return l.car; return null; },
  SUBST: (nw, old, l) => fromArr(toArr(l).map((x) => (equal(x, old) ? nw : x))),
  MAPCAR: (f, l) => fromArr(toArr(l).map((x) => apply(f, [x]))),
  "VL-SORT": (l, f) => fromArr(toArr(l).sort((a, b) => (truthy(apply(f, [a, b])) ? -1 : truthy(apply(f, [b, a])) ? 1 : 0))),
  "=": cmpAll((a, b) => equal(a, b)), "/=": (a, b) => bool(!equal(a, b)), EQUAL: (a, b) => bool(equal(a, b)),
  "<": cmpAll((a, b) => a < b), ">": cmpAll((a, b) => a > b),
  "<=": cmpAll((a, b) => a <= b), ">=": cmpAll((a, b) => a >= b),
  "+": (...a) => a.reduce((x, y) => x + y, 0), "*": (...a) => a.reduce((x, y) => x * y, 1),
  "-": (a, ...b) => (b.length ? b.reduce((x, y) => x - y, a) : -a), "1+": (a) => a + 1,
  LOGAND: (...a) => a.reduce((x, y) => x & y, -1), ZEROP: (x) => bool(x === 0),
  NOT: (x) => bool(!truthy(x)), NULL: (x) => bool(!truthy(x)), TYPE: typeOf,
  STRCAT: (...a) => a.join(""), ITOA: (n) => String(Math.trunc(n)),
  "VL-STRING->LIST": (s) => fromArr([...s].map((c) => c.codePointAt(0))),
  "VL-LIST->STRING": (l) => String.fromCodePoint(...toArr(l)),
  "VL-STRING-TRIM": (chars, s) => { const set = new Set(chars); const a = [...s]; let b = 0, e = a.length; while (b < e && set.has(a[b])) b++; while (e > b && set.has(a[e - 1])) e--; return a.slice(b, e).join(""); },
};

const lookupVar = (env, name) => { for (let e = env; e; e = e.parent) if (e.vars.has(name)) return e.vars.get(name); return null; };

export function evaluate(x, env) {
  if (typeof x === "number" || typeof x === "string" || x === null) return x;
  if (isSym(x)) {
    if (x.sym === "NIL") return null;
    if (x.sym === "T") return T;
    return lookupVar(env, x.sym); // AutoLISP: biến chưa gán = nil
  }
  const [head, ...args] = toArr(x);
  const op = head.sym;
  const setVar = (name, v) => { let e = env; while (e && !e.vars.has(name)) e = e.parent; (e ?? env).vars.set(name, v); };
  const body = (forms, scope) => { let v = null; for (const b of forms) v = evaluate(b, scope); return v; };
  switch (op) {
    case "QUOTE": return args[0];
    case "SETQ": { let v = null; for (let k = 0; k < args.length; k += 2) { v = evaluate(args[k + 1], env); setVar(args[k].sym, v); } return v; }
    case "IF": return truthy(evaluate(args[0], env)) ? evaluate(args[1], env) : args[2] !== undefined ? evaluate(args[2], env) : null;
    case "AND": { for (const a of args) if (!truthy(evaluate(a, env))) return null; return T; }
    case "OR": { for (const a of args) if (truthy(evaluate(a, env))) return T; return null; }
    case "PROGN": return body(args, env);
    case "WHILE": { let v = null; while (truthy(evaluate(args[0], env))) v = body(args.slice(1), env); return v; }
    case "REPEAT": { let v = null; for (let n = evaluate(args[0], env); n > 0; n--) v = body(args.slice(1), env); return v; }
    case "FOREACH": {
      const name = args[0].sym;
      let v = null;
      for (const item of toArr(evaluate(args[1], env))) {
        const scope = { vars: new Map([[name, item]]), parent: env };
        v = body(args.slice(2), scope);
      }
      return v;
    }
    case "COND": {
      for (const clause of args) {
        const [test, ...forms] = toArr(clause);
        const v = evaluate(test, env);
        if (truthy(v)) return forms.length ? body(forms, env) : v;
      }
      return null;
    }
    case "LAMBDA": return makeFn(args[0], args.slice(1));
    case "FUNCTION": return isCons(args[0]) ? evaluate(args[0], env) : args[0];
    case "DEFUN": { fns[args[0].sym] = makeFn(args[1], args.slice(2)); return args[0]; }
  }
  const vals = args.map((a) => evaluate(a, env));
  if (BUILTINS[op]) return BUILTINS[op](...vals);
  if (fns[op]) return apply(fns[op], vals);
  throw new Error(`hàm chưa hỗ trợ trong trình thông dịch kiểm thử: ${op}`);
}

function makeFn(paramList, forms) {
  const params = toArr(paramList).map((p) => p.sym);
  const slash = params.indexOf("/");
  return { params: slash < 0 ? params : params.slice(0, slash), locals: slash < 0 ? [] : params.slice(slash + 1), body: forms };
}

/** Gọi hàm: đối tượng hàm, ký hiệu ('< hoặc tên defun) hoặc tên chuỗi. */
export function apply(f, vals) {
  if (typeof f === "string") f = fns[f.toUpperCase()] ?? BUILTINS[f.toUpperCase()];
  else if (isSym(f)) f = fns[f.sym] ?? BUILTINS[f.sym];
  if (typeof f === "function") return f(...vals);
  if (!f) throw new Error("hàm không tồn tại");
  // AutoLISP dùng phạm vi động: biến cục bộ che biến cùng tên, không có closure
  const env = { vars: new Map(), parent: null };
  f.params.forEach((p, k) => env.vars.set(p, vals[k] ?? null));
  f.locals.forEach((p) => env.vars.set(p, null));
  let v = null;
  for (const b of f.body) v = evaluate(b, env);
  return v;
}

/** Nạp mọi defun trong mã nguồn. Trả danh sách biểu thức cấp ngoài. */
export function loadLisp(src) {
  const forms = parse(src);
  for (const f of forms) if (isSym(f?.car, "DEFUN")) evaluate(f, null);
  return forms;
}

/** Danh sách cặp chấm AutoLISP từ mảng [[mã, giá trị]] (giả lập kết quả entget). */
export const entData = (pairs) => fromArr(pairs.map(([k, v]) => cons(k, v)));
