"use client";

import { useEffect, useMemo, useState } from "react";
import { STAGES, radicalKey, stageRadicals, type Radical } from "@/data/bothu";
import { loadProgress, type Progress } from "@/lib/srs";
import { initTTS } from "@/lib/tts";
import { RadicalCard } from "@/components/RadicalCard";
import { RadicalQuiz } from "@/components/RadicalQuiz";
import { CadWords } from "@/components/CadWords";

const STAGE_KEY = "bothu-stage";

function learnedCount(p: Progress, rs: Radical[]) {
  return rs.filter((r) => (p[radicalKey(r)]?.box ?? 0) > 0).length;
}

// Giai đoạn N mở khi mọi bộ của giai đoạn N-1 đã trả lời đúng ít nhất một lần trong phần Ôn tập
function isUnlocked(p: Progress, stage: number): boolean {
  if (stage === 1) return true;
  const prev = stageRadicals(stage - 1);
  return learnedCount(p, prev) === prev.length;
}

export default function BoThu() {
  const [progress, setProgress] = useState<Progress>({});
  const [stage, setStage] = useState(1);
  const [tab, setTab] = useState<"hoc" | "on" | "cad">("hoc");
  const [selected, setSelected] = useState<Radical | null>(null);

  useEffect(() => {
    initTTS();
    const p = loadProgress();
    setProgress(p);
    try {
      const saved = Number(localStorage.getItem(STAGE_KEY));
      if (saved >= 1 && saved <= 4 && isUnlocked(p, saved)) setStage(saved);
    } catch {}
  }, []);

  function chooseStage(s: number) {
    if (!isUnlocked(progress, s)) return;
    setStage(s);
    setSelected(null);
    try {
      localStorage.setItem(STAGE_KEY, String(s));
    } catch {}
  }

  const rads = useMemo(() => stageRadicals(stage), [stage]);
  // Ôn tập lấy mọi bộ của các giai đoạn đã mở
  const pool = useMemo(
    () => STAGES.filter((s) => isUnlocked(progress, s)).flatMap((s) => stageRadicals(s)),
    [progress],
  );

  return (
    <div className="max-w-2xl mx-auto space-y-6">
      <div>
        <h1 className="text-2xl font-bold">214 bộ thủ phồn thể</h1>
        <p className="text-sm text-stone-500 mt-1">
          Học bộ thủ Khang Hy bằng chữ phồn thể, cách đọc và từ vựng Đài Loan. Có mẹo nhớ, từ ví dụ trong
          xưởng và đời sống, chiết tự từng chữ.
        </p>
      </div>

      {tab !== "cad" && (
      <div className="grid grid-cols-2 sm:grid-cols-4 gap-2">
        {STAGES.map((s) => {
          const rs = stageRadicals(s);
          const open = isUnlocked(progress, s);
          const done = learnedCount(progress, rs);
          return (
            <button
              key={s}
              onClick={() => chooseStage(s)}
              disabled={!open}
              className={`rounded-xl border px-3 py-2 text-left ${
                s === stage
                  ? "border-red-600 bg-red-50 dark:bg-red-950/40"
                  : "border-stone-200 dark:border-stone-800 bg-white dark:bg-stone-900"
              } ${open ? "" : "opacity-50 cursor-not-allowed"}`}
            >
              <span className="block text-sm font-semibold">
                {open ? "" : "🔒 "}Giai đoạn {s}
              </span>
              <span className="block text-xs text-stone-500">
                {done}/{rs.length} bộ đã thuộc
              </span>
            </button>
          );
        })}
      </div>
      )}
      {tab !== "cad" && !isUnlocked(progress, Math.min(stage + 1, 4)) && stage < 4 && (
        <p className="text-xs text-stone-500">
          Trả lời đúng đủ {rads.length} bộ của giai đoạn {stage} trong phần Ôn tập để mở giai đoạn {stage + 1}.
        </p>
      )}

      <div className="flex gap-2">
        {(
          [
            ["hoc", "Học"],
            ["on", "Ôn tập"],
            ["cad", "Từ CAD"],
          ] as const
        ).map(([k, label]) => (
          <button
            key={k}
            onClick={() => setTab(k)}
            className={`px-4 py-1.5 rounded-full text-sm font-medium border ${
              tab === k ? "bg-red-600 border-red-600 text-white" : "border-stone-300 dark:border-stone-700"
            }`}
          >
            {label}
          </button>
        ))}
      </div>

      {tab === "hoc" && (
        <>
          {selected && <RadicalCard r={selected} onClose={() => setSelected(null)} />}
          <div className="grid grid-cols-5 sm:grid-cols-8 gap-2">
            {rads.map((r) => {
              const box = progress[radicalKey(r)]?.box ?? 0;
              return (
                <button
                  key={r.kx}
                  onClick={() => {
                    setSelected(r);
                    window.scrollTo({ top: 0, behavior: "smooth" });
                  }}
                  className={`aspect-square rounded-xl border flex flex-col items-center justify-center ${
                    selected?.kx === r.kx
                      ? "border-red-600"
                      : box > 0
                        ? "border-green-500 bg-green-50 dark:bg-green-950/30"
                        : "border-stone-200 dark:border-stone-800 bg-white dark:bg-stone-900"
                  }`}
                  title={`Bộ ${r.han_viet}`}
                >
                  <span className="font-hanzi-tc text-2xl leading-none">{r.glyph}</span>
                  <span className="text-[10px] text-stone-500 mt-1 truncate max-w-full px-1">{r.han_viet}</span>
                </button>
              );
            })}
          </div>
        </>
      )}

      {tab === "on" && <RadicalQuiz pool={pool} progress={progress} onProgress={setProgress} />}

      {tab === "cad" && <CadWords progress={progress} onProgress={setProgress} />}
    </div>
  );
}
