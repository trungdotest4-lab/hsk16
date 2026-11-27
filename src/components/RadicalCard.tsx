"use client";

import { useEffect, useRef, useState } from "react";
import type HanziWriterType from "hanzi-writer";
import type { Radical } from "@/data/bothu";
import { speak } from "@/lib/tts";

// Hoạt ảnh thứ tự nét. Dữ liệu nét của hanzi-writer tải từ mạng và theo chuẩn
// đại lục; bộ thủ không có dữ liệu (hoặc đang offline) thì báo thay vì để trống.
function StrokeDemo({ char }: { char: string }) {
  const boxRef = useRef<HTMLDivElement>(null);
  const writerRef = useRef<HanziWriterType | null>(null);
  const [state, setState] = useState<"loading" | "ready" | "missing">("loading");

  useEffect(() => {
    let cancelled = false;
    setState("loading");
    (async () => {
      const { default: HanziWriter } = await import("hanzi-writer");
      if (cancelled || !boxRef.current) return;
      boxRef.current.innerHTML = "";
      writerRef.current = HanziWriter.create(boxRef.current, char, {
        width: 120,
        height: 120,
        padding: 8,
        showOutline: true,
        strokeColor: "#dc2626",
        outlineColor: "#e7e5e4",
        delayBetweenStrokes: 250,
        onLoadCharDataSuccess: () => !cancelled && setState("ready"),
        onLoadCharDataError: () => !cancelled && setState("missing"),
      });
    })();
    return () => {
      cancelled = true;
    };
  }, [char]);

  return (
    <div className="flex flex-col items-center gap-1">
      <div
        ref={boxRef}
        className={`w-[120px] h-[120px] rounded-xl border border-stone-200 dark:border-stone-700 bg-white ${state === "missing" ? "hidden" : ""}`}
      />
      {state === "missing" && (
        <div className="w-[120px] h-[120px] rounded-xl border border-dashed border-stone-300 dark:border-stone-700 flex items-center justify-center text-xs text-stone-500 text-center px-2">
          Chưa có dữ liệu thứ tự nét cho {char}
        </div>
      )}
      {state === "ready" && (
        <button
          onClick={() => writerRef.current?.animateCharacter()}
          className="text-xs px-3 py-1 rounded-full border border-stone-300 dark:border-stone-700 hover:border-red-400"
        >
          Xem thứ tự nét {char}
        </button>
      )}
    </div>
  );
}

export function RadicalCard({ r, onClose }: { r: Radical; onClose?: () => void }) {
  const [hideTip, setHideTip] = useState(false);

  return (
    <article className="rounded-2xl border border-stone-200 dark:border-stone-800 bg-white dark:bg-stone-900 p-5 space-y-4">
      <div className="flex items-start gap-4">
        <div className="shrink-0 w-24 h-24 rounded-2xl border-2 border-stone-900 dark:border-stone-100 flex items-center justify-center">
          <span className="font-hanzi-tc text-6xl leading-none">{r.glyph}</span>
        </div>
        <div className="min-w-0 flex-1 space-y-1">
          <p className="text-xs text-stone-500">
            Giai đoạn {r.stage} · Bộ {r.idx} · Khang Hy #{r.kx} · {r.strokes} nét
          </p>
          <h2 className="text-xl font-bold">
            Bộ {r.han_viet} <span className="font-normal text-stone-500">= {r.short_meaning}</span>
          </h2>
          <button
            onClick={() => speak(r.glyph, undefined, "zh-TW")}
            className="text-sm text-stone-600 dark:text-stone-300 hover:text-red-600"
            aria-label="Nghe cách đọc bộ thủ"
          >
            🔊 {r.radical_pinyin} · <span className="font-hanzi-tc">{r.radical_zhuyin}</span>
          </button>
          {r.variant && (
            <p className="text-sm">
              Dạng biến thể: <span className="font-hanzi-tc text-xl">{r.variant}</span>
            </p>
          )}
        </div>
        {onClose && (
          <button onClick={onClose} className="text-stone-400 hover:text-stone-700 text-xl leading-none" aria-label="Đóng">
            ×
          </button>
        )}
      </div>

      <p className="text-sm text-stone-700 dark:text-stone-300 font-hanzi-tc">{r.meaning}</p>

      <div className="rounded-xl bg-amber-50 dark:bg-amber-950/40 border-l-4 border-amber-400 px-4 py-3 text-sm">
        <div className="flex items-center justify-between gap-2 mb-1">
          <span className="font-semibold">Mẹo nhớ 5 giây</span>
          <button onClick={() => setHideTip((v) => !v)} className="text-xs underline text-stone-500">
            {hideTip ? "Hiện" : "Ẩn để tự nhớ"}
          </button>
        </div>
        {hideTip ? <p className="text-stone-400 italic">Thử tự nhớ lại trước khi mở…</p> : <p>{r.mnemonic}</p>}
      </div>

      <div className="flex flex-wrap gap-4 justify-center">
        <StrokeDemo char={r.glyph} />
        {r.variant && r.variant.length === 1 && <StrokeDemo char={r.variant} />}
      </div>

      <div className="space-y-2">
        <h3 className="font-semibold text-sm">3 từ ví dụ (tiếng Hoa Đài Loan)</h3>
        <ul className="divide-y divide-stone-100 dark:divide-stone-800">
          {r.examples.map((e) => (
            <li key={e.word} className="py-2.5 flex gap-3">
              <button
                onClick={() => speak(e.word, undefined, "zh-TW")}
                className="shrink-0 w-8 h-8 rounded-full border border-stone-300 dark:border-stone-700 hover:border-red-400 text-sm"
                aria-label={`Nghe ${e.word}`}
              >
                🔊
              </button>
              <div className="min-w-0 space-y-0.5">
                <p>
                  <span className="font-hanzi-tc text-xl mr-2">{e.word}</span>
                  <span className="text-sm text-stone-500">
                    {e.pinyin} · <span className="font-hanzi-tc">{e.zhuyin}</span>
                  </span>
                </p>
                <p className="text-sm">{e.vi}</p>
                <p className="text-xs text-stone-500">{e.chiet_tu}</p>
              </div>
            </li>
          ))}
        </ul>
      </div>
    </article>
  );
}
