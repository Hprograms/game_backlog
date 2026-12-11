import { useEffect, useState } from "react"
import confetti from "canvas-confetti"
import type { UnlockedTrophy } from "../../../types/models"

// 新しく獲得したトロフィー一覧を紙吹雪演出とともに祝福表示するモーダル

const CONFETTI_DELAY_MS = 300

interface TrophyResultModalProps {
  trophies: UnlockedTrophy[]
  onClose: () => void
}

export function TrophyResultModal({ trophies, onClose }: TrophyResultModalProps) {
  const [showCloseButton, setShowCloseButton] = useState<boolean>(false)

  useEffect(() => {
    const timerId = window.setTimeout(() => {
      confetti({
        particleCount: 120,
        spread: 85,
        origin: { y: 0.6 },
        colors: ["#fbbf24", "#67e8f9", "#c084fc", "#f8fafc"],
        disableForReducedMotion: true,
        zIndex: 1300,
      })
      setShowCloseButton(true)
    }, CONFETTI_DELAY_MS)

    return () => {
      window.clearTimeout(timerId)
    }
  }, [])

  return (
    <div className="animate-overlay-in fixed inset-0 z-[1150] grid place-items-center bg-slate-950/80 p-4">
      <div className="relative w-full max-w-[42rem]">
        {/* 上部のトロフィー獲得ロゴとクラッカー */}
        <div className="pointer-events-none absolute -top-[90px] right-0 left-0 z-[1200] flex h-[90px] items-center justify-center">
          <img
            src="/images/exp_results/cracker.png"
            alt=""
            className="pixelated animate-cracker-left absolute top-1/2 -left-[6%] z-[1201] h-[84px] w-[84px] drop-shadow-[0_4px_8px_rgba(0,0,0,0.6)]"
          />
          <img
            src="/images/trophies/trophy_get.png"
            alt="トロフィーを獲得！"
            className="pixelated animate-stamp-in z-10 h-[90px] w-3/4 object-contain drop-shadow-[0_8px_16px_rgba(0,0,0,0.8)]"
          />
          <img
            src="/images/exp_results/cracker.png"
            alt=""
            className="pixelated animate-cracker-right absolute top-1/2 -right-[6%] z-[1201] h-[84px] w-[84px] drop-shadow-[0_4px_8px_rgba(0,0,0,0.6)]"
          />
        </div>

        <section
          role="dialog"
          aria-modal="true"
          aria-labelledby="trophy-result-title"
          className="animate-modal-in max-h-[88vh] w-full overflow-y-auto rounded-[18px] border border-amber-400/65 bg-gradient-to-br from-slate-800 to-slate-900 p-6 text-center text-slate-50 shadow-[0_0_35px_rgba(251,191,36,0.2)] sm:p-8"
        >
          <h2 id="trophy-result-title" className="sr-only">
            トロフィーを獲得！
          </h2>

          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            {trophies.map((trophy) => (
              <article
                key={trophy.code}
                className="flex flex-col items-center gap-2.5 rounded-xl border border-slate-400/20 bg-slate-900/70 px-4 py-5"
              >
                <img
                  src={trophy.image_path}
                  alt=""
                  className="pixelated h-28 w-28 object-contain drop-shadow-[0_0_14px_rgba(251,191,36,0.45)]"
                />
                <h3 className="text-base font-bold text-slate-50">{trophy.name}</h3>
                <p className="text-sm leading-relaxed text-slate-300">
                  {trophy.description}
                </p>
              </article>
            ))}
          </div>

          {showCloseButton && (
            <button
              type="button"
              onClick={onClose}
              className="mx-auto mt-6 block min-w-[8rem] rounded-lg border border-slate-400/35 bg-slate-700/80 px-5 py-2 text-sm font-bold text-slate-200 transition hover:border-amber-400 hover:bg-slate-600"
            >
              閉じる
            </button>
          )}
        </section>
      </div>
    </div>
  )
}
