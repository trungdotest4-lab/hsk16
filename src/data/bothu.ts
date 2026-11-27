// 214 bộ thủ Khang Hy (chữ phồn thể, cách đọc Đài Loan) cho người học ở Đài Loan.
// Dữ liệu sinh bằng scripts/bothu/build.mjs; KHÔNG trộn với dữ liệu HSK (giản thể).
// Đặc tả: docs/bo-thu-214.md
import data from "./bothu.json";

export type RadicalExample = {
  word: string;
  pinyin: string;
  zhuyin: string;
  vi: string;
  chiet_tu: string;
};

export type Radical = {
  stage: number; // giai đoạn 1-4
  idx: number; // thứ tự trong giai đoạn
  kx: number; // số Khang Hy 1-214
  glyph: string;
  variant: string | null; // dạng biến thể (亻, 氵, 青...)
  strokes: number;
  han_viet: string;
  meaning: string;
  short_meaning: string;
  radical_pinyin: string;
  radical_zhuyin: string;
  mnemonic: string;
  examples: RadicalExample[];
};

export const RADICALS = data as Radical[];
export const STAGES = [1, 2, 3, 4] as const;

export function stageRadicals(stage: number): Radical[] {
  return RADICALS.filter((r) => r.stage === stage).sort((a, b) => a.idx - b.idx);
}

// Khóa tiến độ dùng chung cơ chế SRS (lib/srs.ts): "bt:<số Khang Hy>"
export function radicalKey(r: Radical): string {
  return `bt:${r.kx}`;
}
