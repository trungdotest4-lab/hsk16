"use client";

import { useEffect, useRef, useState } from "react";
import {
  cadKey,
  loadCadWords,
  mergeCadWords,
  parseCadWordsFile,
  saveCadWords,
  type CadWord,
} from "@/lib/cadWords";
import { isDue, review, saveProgress, type Progress } from "@/lib/srs";
import { pushOne } from "@/lib/sync";
import { speak } from "@/lib/tts";

const SESSION = 10;

function shuffle<T>(a: T[]): T[] {
  const b = [...a];
  for (let i = b.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [b[i], b[j]] = [b[j], b[i]];
  }
  return b;
}

// Từ phồn thể chuyên ngành CAD nhập từ file của trợ lý dịch trên máy tính: xem danh sách, nghe, ôn flashcard
export function CadWords({ progress, onProgress }: { progress: Progress; onProgress: (p: Progress) => void }) {
  const [words, setWords] = useState<CadWord[]>([]);
  const [mode, setMode] = useState<"list" | "card">("list");
  const [msg, setMsg] = useState<{ text: string; error?: boolean } | null>(null);
  const [ttsWarning, setTtsWarning] = useState(false);
  const [queue, setQueue] = useState<CadWord[]>([]);
  const [idx, setIdx] = useState(0);
  const [flipped, setFlipped] = useState(false);
  const [answering, setAnswering] = useState(false);
  const fileRef = useRef<HTMLInputElement>(null);

  useEffect(() => {
    setWords(loadCadWords());
  }, []);

  const dueCount = words.filter((w) => isDue(progress, cadKey(w))).length;

  async function onFile(e: React.ChangeEvent<HTMLInputElement>) {
    const file = e.target.files?.[0];
    e.target.value = "";
    if (!file) return;
    try {
      const { words: incoming, bad } = parseCadWordsFile(await file.text());
      const r = mergeCadWords(words, incoming);
      setWords(r.list);
      saveCadWords(r.list);
      const parts = [`Đã nhập ${r.added} từ mới`];
      if (r.updated) parts.push(`cập nhật ${r.updated} từ`);
      if (r.same) parts.push(`${r.same} từ đã có`);
      if (bad) parts.push(`bỏ qua ${bad} mục không đọc được`);
      setMsg({ text: parts.join(", ") + "." });
    } catch (err) {
      setMsg({ text: err instanceof Error ? err.message : "Không đọc được file.", error: true });
    }
  }

  function remove(w: CadWord) {
    if (!confirm(`Xóa ${w.tc} khỏi danh sách?`)) return;
    const list = words.filter((x) => x.tc !== w.tc);
    setWords(list);
    saveCadWords(list);
  }

  function startCards(all = false) {
    const due = words.filter((w) => isDue(progress, cadKey(w)));
    setQueue(shuffle(all || due.length === 0 ? words : due).slice(0, SESSION));
    setIdx(0);
    setFlipped(false);
    setMode("card");
  }

  function answer(known: boolean) {
    const w = queue[idx];
    if (!w || answering) return;
    setAnswering(true);
    const key = cadKey(w);
    const p = review(progress, key, known);
    onProgress(p);
    saveProgress(p);
    pushOne(key, p[key].box, p[key].due);
    if (!known) setQueue((q) => [...q, w]); // chưa thuộc: quay lại cuối hàng
    setFlipped(false);
    // đợi thẻ úp lại rồi mới đổi từ để không lộ mặt sau
    setTimeout(() => {
      setIdx((i) => i + 1);
      setAnswering(false);
    }, 250);
  }

  const ttsHint = ttsWarning && (
    <p className="text-xs text-amber-600">
      Máy chưa phát được âm thanh. Nếu đang mở trong Zalo/Messenger, hãy chọn &quot;Mở bằng Safari/Chrome&quot;.
      Vẫn không nghe được thì vào Cài đặt máy, phần ngôn ngữ và giọng đọc, tải giọng tiếng Trung (Đài Loan).
    </p>
  );

  const card = queue[idx];

  return (
    <div className="space-y-4">
      <div className="rounded-2xl border border-stone-200 dark:border-stone-800 bg-white dark:bg-stone-900 p-4 space-y-3">
        <p className="text-sm text-stone-600 dark:text-stone-400">
          Từ phồn thể bạn bấm &quot;Lưu để ôn tập&quot; trong trợ lý dịch bản vẽ CAD trên máy tính. Nhập file{" "}
          <span className="font-mono text-xs">saved-cad-words.json</span> (trong thư mục{" "}
          <span className="font-mono text-xs">C:\CadDich\data</span>) để nghe phát âm và ôn flashcard.
        </p>
        <div className="flex flex-wrap items-center gap-2">
          <button
            onClick={() => fileRef.current?.click()}
            className="px-4 py-2 rounded-full bg-red-600 text-white text-sm font-medium hover:bg-red-700"
          >
            Nhập file từ trợ lý CAD
          </button>
          <input ref={fileRef} type="file" accept=".json,application/json" className="hidden" onChange={onFile} />
          {words.length > 0 && (
            <span className="text-sm text-stone-500">
              {words.length} từ, {dueCount} từ đến hạn ôn
            </span>
          )}
        </div>
        {msg && <p className={`text-sm ${msg.error ? "text-red-600" : "text-green-700 dark:text-green-400"}`}>{msg.text}</p>}
      </div>

      {words.length > 0 && (
        <div className="flex gap-2">
          <button
            onClick={() => setMode("list")}
            className={`px-4 py-1.5 rounded-full text-sm font-medium border ${
              mode === "list" ? "bg-stone-800 border-stone-800 text-white dark:bg-stone-200 dark:text-stone-900" : "border-stone-300 dark:border-stone-700"
            }`}
          >
            Danh sách
          </button>
          <button
            onClick={() => startCards()}
            className={`px-4 py-1.5 rounded-full text-sm font-medium border ${
              mode === "card" ? "bg-stone-800 border-stone-800 text-white dark:bg-stone-200 dark:text-stone-900" : "border-stone-300 dark:border-stone-700"
            }`}
          >
            Flashcard
          </button>
        </div>
      )}

      {mode === "list" && (
        <ul className="space-y-2">
          {words.map((w) => (
            <li
              key={w.tc}
              className="rounded-xl border border-stone-200 dark:border-stone-800 bg-white dark:bg-stone-900 p-3 flex items-start gap-3"
            >
              <button
                onClick={() => speak(w.tc, () => setTtsWarning(true), "zh-TW")}
                className="shrink-0 w-10 h-10 rounded-full border border-stone-300 dark:border-stone-700 hover:bg-stone-100 dark:hover:bg-stone-800"
                aria-label={`Nghe ${w.tc}`}
              >
                🔊
              </button>
              <div className="min-w-0 flex-1">
                <p className="flex flex-wrap items-baseline gap-x-3">
                  <span className="font-hanzi-tc text-2xl">{w.tc}</span>
                  <span className="text-sm">{w.pinyin}</span>
                  <span className="font-hanzi-tc text-sm text-stone-500">{w.zhuyin}</span>
                </p>
                <p className="text-sm mt-0.5">
                  {w.vi}
                  {w.check && <span className="ml-2 text-xs text-amber-600">(chưa thẩm định)</span>}
                </p>
                {w.context && w.context !== w.tc && (
                  <p className="font-hanzi-tc text-xs text-stone-500 mt-1 break-words">{w.context}</p>
                )}
              </div>
              <button onClick={() => remove(w)} className="shrink-0 text-xs text-stone-400 hover:text-red-600 px-1" aria-label={`Xóa ${w.tc}`}>
                Xóa
              </button>
            </li>
          ))}
        </ul>
      )}

      {mode === "card" &&
        (card ? (
          <div className="max-w-md mx-auto space-y-4">
            <div className="text-right text-sm text-stone-500">
              Thẻ {idx + 1}/{queue.length}
            </div>
            <div className={`flip-card cursor-pointer select-none ${flipped ? "flipped" : ""}`} onClick={() => setFlipped((f) => !f)}>
              <div className="flip-inner relative h-80">
                <div className="flip-face absolute inset-0 rounded-3xl border border-stone-200 dark:border-stone-800 bg-white dark:bg-stone-900 flex flex-col items-center justify-center gap-4 px-6">
                  <span className={`font-hanzi-tc text-center ${card.tc.length > 3 ? "text-6xl" : "text-7xl"}`}>{card.tc}</span>
                  <span className="text-xs text-stone-400">Chạm để xem nghĩa</span>
                </div>
                <div className="flip-back flip-face absolute inset-0 rounded-3xl bg-red-600 text-white flex flex-col items-center justify-center gap-2 px-6 text-center overflow-y-auto">
                  <span className="font-hanzi-tc text-4xl">{card.tc}</span>
                  <span className="text-xl font-medium">{card.pinyin}</span>
                  <span className="font-hanzi-tc text-base opacity-90">{card.zhuyin}</span>
                  <span className="text-base">{card.vi}</span>
                  {card.check && <span className="text-xs opacity-80">(nghĩa chưa thẩm định)</span>}
                </div>
              </div>
            </div>
            <div className="flex justify-center">
              <button
                onClick={() => speak(card.tc, () => setTtsWarning(true), "zh-TW")}
                className="px-5 py-2 rounded-full border border-stone-300 dark:border-stone-700 text-sm hover:bg-stone-100 dark:hover:bg-stone-800"
              >
                🔊 Nghe phát âm
              </button>
            </div>
            {ttsHint}
            <div className="grid grid-cols-2 gap-3">
              <button
                onClick={() => answer(false)}
                className="py-3 rounded-2xl border-2 border-red-200 dark:border-red-900 text-red-600 font-medium hover:bg-red-50 dark:hover:bg-red-950"
              >
                Chưa thuộc
              </button>
              <button
                onClick={() => answer(true)}
                className="py-3 rounded-2xl border-2 border-green-200 dark:border-green-900 text-green-600 font-medium hover:bg-green-50 dark:hover:bg-green-950"
              >
                Đã thuộc
              </button>
            </div>
          </div>
        ) : (
          <div className="text-center space-y-4 py-8">
            <p className="text-lg font-semibold">Xong phiên ôn từ CAD.</p>
            <p className="text-sm text-stone-500">Còn {dueCount} từ đến hạn ôn.</p>
            <button
              onClick={() => startCards(dueCount === 0)}
              className="px-6 py-3 rounded-full bg-red-600 text-white font-medium hover:bg-red-700"
            >
              {dueCount ? "Ôn tiếp" : "Ôn lại tất cả"}
            </button>
          </div>
        ))}

      {mode === "list" && ttsHint}
    </div>
  );
}
