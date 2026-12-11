import { formatElapsedTimer } from "../../../lib/formatPlayTime"

// プレイ時間計測中に画面下部へ浮かせて表示するフローティングタイマーバー

interface FloatingTimerBarProps {
  gameTitle: string
  elapsedSeconds: number
  warningMessage: string | null
  onPause: () => void
}

export function FloatingTimerBar({
  gameTitle,
  elapsedSeconds,
  warningMessage,
  onPause,
}: FloatingTimerBarProps) {
  return (
    <div className="fixed bottom-5 left-1/2 z-[1000] w-max max-w-[calc(100vw-2rem)] -translate-x-1/2 rounded-2xl border border-cyan-400/35 bg-slate-900/95 text-slate-50 shadow-[0_8px_30px_rgba(0,0,0,0.45),0_0_18px_rgba(0,229,255,0.12)] backdrop-blur-md">
      {warningMessage && (
        <div className="px-4 pt-2 text-center text-xs font-bold text-red-400">
          {warningMessage}
        </div>
      )}

      <div className="flex items-center gap-3 px-4 py-3 sm:gap-5">
        <div className="flex min-w-0 items-center gap-2">
          <img
            src="/images/exp_results/hourglass.png"
            alt="タイマー"
            className="pixelated h-11 w-11 object-contain sm:h-12 sm:w-12"
          />
          <span className="max-w-[7rem] truncate text-sm font-semibold sm:max-w-[12rem]">
            {gameTitle}
          </span>
        </div>

        <div className="font-mono text-lg font-bold tabular-nums text-cyan-300 sm:text-xl">
          {formatElapsedTimer(elapsedSeconds)}
        </div>

        <button
          type="button"
          onClick={onPause}
          title="計測一時停止"
          className="inline-flex h-9 w-9 items-center justify-center rounded-lg border border-red-500 bg-red-600 text-white transition hover:-translate-y-0.5 hover:bg-red-700"
        >
          <span className="material-symbols-outlined text-xl">pause</span>
        </button>
      </div>
    </div>
  )
}
