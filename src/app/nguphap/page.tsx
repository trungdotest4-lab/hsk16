"use client";

import { useEffect, useMemo, useState } from "react";
import { GRAMMAR } from "@/data/grammar";
import { LevelPicker, useLevel } from "@/components/LevelPicker";
import { initTTS, speak } from "@/lib/tts";

export default function NguPhap() {
  const [level, setLevel] = useLevel();
  const [query, setQuery] = useState("");
  const [open, setOpen] = useState<string | null>(null);
  const [showPinyin, setShowPinyin] = useState(true);

  useEffect(() => {
    initTTS();
  }, []);

  useEffect(() => {
    setOpen(null);
  }, [level]);

  const points = useMemo(() => {
    const q = query.trim().toLowerCase();
    const all = GRAMMAR[level] ?? [];
    if (!q) return all;
    return all.filter((p) =>
      [p.title, p.note, p.pattern ?? "", ...p.ex.flatMap((e) => [e.h, e.vi])]
        .join(" ")
        .toLowerCase()
        .includes(q),
    );
  }, [level, query]);

  return (
    <div className="max-w-2xl mx-auto space-y-6">
      <div className="space-y-3">
        <div>
          <h1 className="text-2xl font-bold">Ngữ pháp HSK</h1>
          <p className="text-sm text-stone-500 mt-1">
            Các điểm ngữ pháp trọng tâm từng cấp, kèm cấu trúc và câu ví dụ có phát âm.
          </p>
        </div>
        <LevelPicker level={level} onChange={setLevel} />
        <div className="flex gap-2 items-center">
          <input
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Tìm: 把, so sánh, bổ ngữ..."
            className="flex-1 min-w-0 rounded-full border border-stone-300 dark:border-stone-700 bg-white dark:bg-stone-900 px-4 py-2 text-sm outline-none focus:border-red-400"
          />
          <button
            onClick={() => setShowPinyin((v) => !v)}
            className="shrink-0 rounded-full border border-stone-300 dark:border-stone-700 px-3 py-2 text-sm hover:border-red-400"
          >
            {showPinyin ? "Ẩn pinyin" : "Hiện pinyin"}
          </button>
        </div>
      </div>

      <p className="text-sm text-stone-500">
        HSK{level}: {points.length} điểm ngữ pháp{query ? " khớp tìm kiếm" : ""}
      </p>

      <ol className="space-y-3">
        {points.map((p, i) => {
          const isOpen = open === p.id;
          return (
            <li
              key={p.id}
              className="rounded-2xl border border-stone-200 dark:border-stone-800 bg-white dark:bg-stone-900 overflow-hidden"
            >
              <button
                onClick={() => setOpen(isOpen ? null : p.id)}
                className="w-full text-left px-5 py-4 flex items-start gap-3"
                aria-expanded={isOpen}
              >
                <span className="text-red-600 font-semibold tabular-nums shrink-0">{i + 1}.</span>
                <span className="flex-1 font-semibold">{p.title}</span>
                <span className="text-stone-400 shrink-0">{isOpen ? "−" : "+"}</span>
              </button>
              {isOpen && (
                <div className="px-5 pb-5 space-y-3 border-t border-stone-100 dark:border-stone-800 pt-4">
                  {p.pattern && (
                    <p className="font-hanzi text-sm rounded-lg bg-red-50 dark:bg-red-950/40 text-red-800 dark:text-red-200 px-3 py-2">
                      {p.pattern}
                    </p>
                  )}
                  <p className="text-sm text-stone-700 dark:text-stone-300 leading-relaxed">{p.note}</p>
                  <ul className="space-y-2.5">
                    {p.ex.map((e) => (
                      <li key={e.h} className="flex gap-3 items-start">
                        <button
                          onClick={() => speak(e.h)}
                          className="shrink-0 mt-0.5 w-8 h-8 rounded-full border border-stone-300 dark:border-stone-700 hover:border-red-400 text-sm"
                          aria-label="Nghe câu ví dụ"
                        >
                          🔊
                        </button>
                        <div className="min-w-0">
                          <p className="font-hanzi text-lg leading-snug">{e.h}</p>
                          {showPinyin && <p className="text-sm text-stone-500">{e.p}</p>}
                          <p className="text-sm text-stone-600 dark:text-stone-400 italic">{e.vi}</p>
                        </div>
                      </li>
                    ))}
                  </ul>
                </div>
              )}
            </li>
          );
        })}
      </ol>

      {points.length === 0 && (
        <p className="text-center text-stone-500 py-8">Không tìm thấy điểm ngữ pháp nào.</p>
      )}
    </div>
  );
}
