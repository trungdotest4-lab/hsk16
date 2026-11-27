import type { GrammarPoint } from "./types";
import { HSK1 } from "./hsk1";
import { HSK2 } from "./hsk2";
import { HSK3 } from "./hsk3";
import { HSK4 } from "./hsk4";
import { HSK5 } from "./hsk5";
import { HSK6 } from "./hsk6";

export type { GrammarPoint, GrammarExample } from "./types";

export const GRAMMAR: Record<number, GrammarPoint[]> = {
  1: HSK1,
  2: HSK2,
  3: HSK3,
  4: HSK4,
  5: HSK5,
  6: HSK6,
};
