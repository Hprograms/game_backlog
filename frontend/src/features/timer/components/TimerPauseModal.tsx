import { useState } from "react"
import { formatElapsedTimer } from "../../../lib/formatPlayTime"

// タイマーを一時停止したときに表示する確認モーダル
// 「EXPを獲得して終了（クリアチェック含む）」「計測を再開」「破棄して閉じる」を選択できる

interface TimerPauseModalProps {
  gameTitle: string
  gameImageUrl: string | null
  elapsedSeconds: number
  isSubmitting: boolean
  errorMessage: string | null
  onSave: (isCleared: boolean) => void
  onResume: () => void
  onCancel: () => void
}

export function TimerPauseModal({
  gameTitle,
  gameImageUrl,
  elapsedSeconds,
  isSubmitting,
  errorMessage,
  onSave,
  onResume,
  onCancel,
}: TimerPauseModalProps) {
  const [isCleared, setIsCleared] = useState<boolean>(false)
  const resultMinutes = Math.floor(elapsedSeconds / 60)

  let saveButtonLabel = "EXPを獲得して終了"
  let saveButtonColorClass = "bg-blue-600 text-white hover:bg-blue-500"
  if (isCleared) {
    saveButtonLabel = "クリアボーナスを含めてEXPを獲得"
    saveButtonColorClass = "bg-amber-400 text-slate-950 hover:bg-amber-300"
  }
  if (isSubmitting) {
    saveButtonLabel = "保存中..."
  }

  return (
    <div className="animate-overlay-in fixed inset-0 z-[1100] grid place-items-center bg-black/75 p-4 backdrop-blur-sm">
      <div
        role="dialog"
        aria-modal="true"
        className="w-full max-w-[24rem] rounded-2xl border border-cyan-300/40 bg-gradient-to-br from-slate-800 to-slate-900 p-7 shadow-[0_10px_40px_rgba(0,0,0,0.6),0_0_20px_rgba(0,229,255,0.15)]"
      >
        <h3 className="mb-5 flex items-center justify-center gap-1.5 text-lg font-bold text-slate-50">
          <span className="material-symbols-outlined">pause_circle</span>
          <span>計測一時停止中...</span>
        </h3>

        {/* 対象ゲーム情報 */}
        <div className="mb-5 flex items-center gap-3.5 rounded-lg border border-white/10 bg-slate-900/60 p-3">
          {gameImageUrl && (
            <img
              src={gameImageUrl}
              alt={gameTitle}
              className="h-[84px] w-[60px] shrink-0 rounded object-cover"
            />
          )}
          <div className="line-clamp-2 text-sm font-semibold text-slate-200">
            {gameTitle}
          </div>
        </div>

        {/* 計測時間表示 */}
        <div className="mb-1 text-center font-mono text-4xl font-extrabold tracking-wider text-cyan-400 drop-shadow-[0_0_12px_rgba(0,229,255,0.4)]">
          {formatElapsedTimer(elapsedSeconds)}
        </div>
        <p className="mb-6 text-center text-sm text-slate-400">
          現在のプレイ時間:{" "}
          <strong className="text-base text-cyan-300">{resultMinutes}</strong> 分
        </p>

        {/* クリア記録トグルスイッチ */}
        <label className="flex cursor-pointer items-center justify-center gap-3 rounded-xl bg-black/25 p-3.5">
          <input
            type="checkbox"
            checked={isCleared}
            onChange={(event) => setIsCleared(event.target.checked)}
            className="h-5 w-5 accent-emerald-500"
          />
          <span className="flex items-center gap-2 text-sm font-bold text-slate-50">
            <img
              src="/images/exp_results/cracker.png"
              alt=""
              className="pixelated h-7 w-7"
            />
            <span>ゲームクリアとして記録</span>
          </span>
        </label>

        {isCleared && (
          <p className="mt-2 text-center text-xs font-bold leading-relaxed text-amber-300">
            ※特大クリアボーナスを獲得します！
            <br />
            以降、未クリア状態に戻すことはできません。
          </p>
        )}

        {/* アクションボタン群 */}
        <div className="mt-6 flex flex-col gap-2.5">
          <button
            type="button"
            disabled={isSubmitting}
            onClick={() => onSave(isCleared)}
            className={`w-full rounded-lg px-4 py-2.5 text-sm font-bold transition disabled:opacity-60 ${saveButtonColorClass}`}
          >
            {saveButtonLabel}
          </button>

          <button
            type="button"
            disabled={isSubmitting}
            onClick={onResume}
            className="inline-flex w-full items-center justify-center gap-1 rounded-lg border border-slate-300/40 px-4 py-2.5 text-sm font-bold text-slate-100 transition hover:bg-white/10"
          >
            <span className="material-symbols-outlined text-base">play_arrow</span>
            <span>計測を再開する</span>
          </button>

          <button
            type="button"
            disabled={isSubmitting}
            onClick={onCancel}
            className="mt-1 w-full py-1.5 text-xs font-semibold text-red-400 transition hover:text-red-300"
          >
            破棄して閉じる
          </button>
        </div>

        {errorMessage && (
          <p role="alert" className="mt-3 text-center text-xs text-red-300">
            {errorMessage}
          </p>
        )}
      </div>
    </div>
  )
}
