"use client";

import { useEffect, useMemo, useRef, useState } from "react";
import { RADICALS, radicalKey, type Radical } from "@/data/bothu";
import { isDue, review, saveProgress, type Progress } from "@/lib/srs";
import { pushOne } from "@/lib/sync";
import { RadicalCard } from "@/components/RadicalCard";

// Đố nhanh 30 giây, 3 kiểu (theo docs/bo-thu-214.md):
//  a) cho từ ví dụ -> chọn bộ thủ có trong từ
//  b) cho nghĩa -> chọn bộ thủ
//  c) cho bộ thủ -> gõ lại một từ ví dụ
// Sai hoặc hết giờ: hiện giải thích, câu đó quay lại cuối hàng để làm lại.
// Chu kỳ ôn lặp ngắt quãng 1-3-7-14 ngày dùng chung lib/srs.ts.

const SECONDS = 30;
const SESSION = 10;

type Kind = "word" | "meaning" | "type";
type Question = { r: Radical; kind: Kind; options: Radical[]; exIdx: number };

function shuffle<T>(a: T[]): T[] {
  const b = [...a];
  for (let i = b.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [b[i], b[j]] = [b[j], b[i]];
  }
  return b;
}

// Bộ nhiễu không được xuất hiện trong từ/chiết tự của câu hỏi, để chỉ có một đáp án đúng
function distractors(r: Radical, text: string): Radical[] {
  const pool = RADICALS.filter(
    (x) =>
      x.kx !== r.kx &&
      !text.includes(x.glyph) &&
      !(x.variant && text.includes(x.variant)) &&
      x.short_meaning !== r.short_meaning,
  );
  return shuffle(pool).slice(0, 3);
}

function makeQuestion(r: Radical): Question {
  const kind: Kind = (["word", "meaning", "type"] as const)[Math.floor(Math.random() * 3)];
  const exIdx = Math.floor(Math.random() * r.examples.length);
  const ex = r.examples[exIdx];
  const text = kind === "word" ? ex.word + ex.chiet_tu : "";
  return { r, kind, exIdx, options: shuffle([r, ...distractors(r, text)]) };
}

export function buildSession(pool: Radical[], progress: Progress): Radical[] {
  // ưu tiên bộ đã học mà đến hạn ôn, sau đó bộ chưa học theo thứ tự giai đoạn
  const learnedDue = pool.filter((r) => progress[radicalKey(r)] && isDue(progress, radicalKey(r)));
  const fresh = pool.filter((r) => !progress[radicalKey(r)]);
  return [...shuffle(learnedDue), ...fresh].slice(0, SESSION);
}

export function RadicalQuiz({
  pool,
  progress,
  onProgress,
}: {
  pool: Radical[];
  progress: Progress;
  onProgress: (p: Progress) => void;
}) {
  const [queue, setQueue] = useState<Question[]>([]);
  const [started, setStarted] = useState(false);
  const [left, setLeft] = useState(SECONDS);
  const [result, setResult] = useState<null | { ok: boolean; picked?: string }>(null);
  const [typed, setTyped] = useState("");
  const [score, setScore] = useState({ ok: 0, wrong: 0 });
  const progressRef = useRef(progress);
  progressRef.current = progress;

  const cur = queue[0];
  const dueCount = useMemo(() => buildSession(pool, progress).length, [pool, progress]);

  function start() {
    setQueue(buildSession(pool, progressRef.current).map(makeQuestion));
    setScore({ ok: 0, wrong: 0 });
    setResult(null);
    setStarted(true);
  }

  // đếm ngược 30 giây cho mỗi câu
  useEffect(() => {
    if (!cur || result) return;
    setLeft(SECONDS);
    const t = setInterval(() => setLeft((s) => s - 1), 1000);
    return () => clearInterval(t);
  }, [cur, result]);

  useEffect(() => {
    if (cur && !result && left <= 0) answer(false, "Hết giờ");
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [left]);

  function answer(ok: boolean, picked?: string) {
    if (!cur || result) return;
    const key = radicalKey(cur.r);
    const p = review(progressRef.current, key, ok);
    saveProgress(p);
    onProgress(p);
    pushOne(key, p[key].box, p[key].due);
    setScore((s) => ({ ok: s.ok + (ok ? 1 : 0), wrong: s.wrong + (ok ? 0 : 1) }));
    setResult({ ok, picked });
  }

  function next() {
    if (!cur) return;
    setQueue((q) => {
      const [head, ...rest] = q;
      // sai thì phải làm lại: đưa về cuối hàng với câu hỏi mới
      return result && !result.ok ? [...rest, makeQuestion(head.r)] : rest;
    });
    setResult(null);
    setTyped("");
  }

  if (!started || (!cur && started)) {
    const finished = started && !cur;
    return (
      <div className="rounded-2xl border border-stone-200 dark:border-stone-800 bg-white dark:bg-stone-900 p-6 text-center space-y-3">
        {finished && (
          <p className="text-lg font-semibold">
            Xong lượt ôn: {score.ok} câu đúng, {score.wrong} lần sai
          </p>
        )}
        <p className="text-sm text-stone-600 dark:text-stone-400">
          Mỗi lượt {SESSION} câu, mỗi câu {SECONDS} giây. Bộ trả lời đúng sẽ quay lại sau 1, 3, 7, rồi 14 ngày.
        </p>
        {dueCount > 0 ? (
          <button onClick={start} className="px-5 py-2.5 rounded-full bg-red-600 text-white font-medium">
            {finished ? "Ôn lượt tiếp" : "Bắt đầu ôn"} ({dueCount} bộ)
          </button>
        ) : (
          <p className="text-sm">Hôm nay chưa có bộ nào đến hạn ôn. Quay lại sau nhé!</p>
        )}
      </div>
    );
  }

  const ex = cur.r.examples[cur.exIdx];
  const answers = new Set(cur.r.examples.map((e) => e.word));

  return (
    <div className="space-y-4">
      <div className="flex items-center justify-between text-sm text-stone-500">
        <span>Còn {queue.length} câu</span>
        <span className={left <= 5 && !result ? "text-red-600 font-semibold" : ""}>{result ? "" : `${left}s`}</span>
      </div>
      <div className="h-1.5 rounded-full bg-stone-100 dark:bg-stone-800 overflow-hidden">
        <div className="h-full bg-red-500 transition-all" style={{ width: `${result ? 0 : (left / SECONDS) * 100}%` }} />
      </div>

      <div className="rounded-2xl border border-stone-200 dark:border-stone-800 bg-white dark:bg-stone-900 p-6 space-y-4">
        {cur.kind === "word" && (
          <>
            <p className="text-sm text-stone-500">Từ này có chứa bộ thủ nào?</p>
            <p className="text-center">
              <span className="font-hanzi-tc text-5xl">{ex.word}</span>
              <span className="block text-sm text-stone-500 mt-1">{ex.vi}</span>
            </p>
          </>
        )}
        {cur.kind === "meaning" && (
          <>
            <p className="text-sm text-stone-500">Bộ thủ nào có nghĩa:</p>
            {/* chỉ hiện nghĩa ngắn: phần giải thích dài có chứa dạng biến thể, lộ đáp án */}
            <p className="text-center text-2xl font-semibold">{cur.r.short_meaning}</p>
          </>
        )}
        {cur.kind === "type" && (
          <>
            <p className="text-sm text-stone-500">Gõ lại một từ ví dụ có bộ này (chữ phồn thể):</p>
            <p className="text-center">
              <span className="font-hanzi-tc text-6xl">{cur.r.glyph}</span>
              <span className="block text-sm text-stone-500 mt-1">
                Bộ {cur.r.han_viet} = {cur.r.short_meaning}
              </span>
            </p>
            <p className="text-xs text-stone-500 text-center">
              Gợi ý nghĩa: {cur.r.examples.map((e) => e.vi).join(" · ")}
            </p>
            {!result && (
              <form
                className="flex gap-2"
                onSubmit={(e) => {
                  e.preventDefault();
                  answer(answers.has(typed.trim()), typed.trim());
                }}
              >
                <input
                  value={typed}
                  onChange={(e) => setTyped(e.target.value)}
                  autoFocus
                  lang="zh-TW"
                  className="flex-1 min-w-0 rounded-full border border-stone-300 dark:border-stone-700 bg-white dark:bg-stone-950 px-4 py-2 font-hanzi-tc text-lg outline-none focus:border-red-400"
                  placeholder="例如：工作"
                />
                <button className="px-4 rounded-full bg-red-600 text-white">Trả lời</button>
                <button type="button" onClick={() => answer(false, "")} className="px-3 rounded-full border border-stone-300 dark:border-stone-700 text-sm">
                  Không biết
                </button>
              </form>
            )}
          </>
        )}

        {cur.kind !== "type" && (
          <div className="grid grid-cols-2 gap-3">
            {cur.options.map((o) => {
              const isAns = o.kx === cur.r.kx;
              const picked = result?.picked === o.glyph;
              const tone = !result
                ? "border-stone-300 dark:border-stone-700 hover:border-red-400"
                : isAns
                  ? "border-green-600 bg-green-50 dark:bg-green-950/40"
                  : picked
                    ? "border-red-600 bg-red-50 dark:bg-red-950/40"
                    : "border-stone-200 dark:border-stone-800 opacity-60";
              return (
                <button
                  key={o.kx}
                  disabled={!!result}
                  onClick={() => answer(isAns, o.glyph)}
                  className={`rounded-xl border-2 py-3 ${tone}`}
                >
                  <span className="font-hanzi-tc text-4xl">{o.glyph}</span>
                  {result && <span className="block text-xs mt-1">{o.han_viet}</span>}
                </button>
              );
            })}
          </div>
        )}

        {result && (
          <div className="space-y-3">
            <p className={`font-semibold ${result.ok ? "text-green-700 dark:text-green-400" : "text-red-600"}`}>
              {result.ok
                ? "Đúng rồi!"
                : result.picked === "Hết giờ"
                  ? "Hết giờ. Xem lại rồi làm lại câu này nhé."
                  : cur.kind === "type"
                    ? `Chưa đúng${result.picked ? ` ("${result.picked}")` : ""}. Đáp án: ${[...answers].join(", ")}`
                    : `Chưa đúng. Đáp án là bộ ${cur.r.glyph} (${cur.r.han_viet}).`}
            </p>
            {!result.ok && <RadicalCard r={cur.r} />}
            <button onClick={next} className="w-full py-2.5 rounded-full bg-red-600 text-white font-medium">
              {result.ok ? "Câu tiếp" : "Làm lại sau"}
            </button>
          </div>
        )}
      </div>
    </div>
  );
}
