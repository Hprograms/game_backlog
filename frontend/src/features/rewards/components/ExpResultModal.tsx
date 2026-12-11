import { useEffect, useRef, useState } from "react"
import confetti from "canvas-confetti"
import { formatPlayTime } from "../../../lib/formatPlayTime"
import type { ExpBreakdownItem, ExpResultData } from "../../../types/models"

// 経験値獲得・レベルアップ演出を表示するモーダルコンポーネント
// プログレスバーを段階的に伸ばし、レベルアップ時はクラッカーとクロス紙吹雪を再生する

const INITIAL_ANIMATION_DELAY_MS = 500
const BAR_TRANSITION_DURATION_MS = 950
const BAR_RESET_WAIT_MS = 80
const CONFETTI_DELAY_MS = 150
const CLOSE_BUTTON_AFTER_LEVELUP_MS = 1400

interface ExpResultModalProps {
  data: ExpResultData
  onClose: () => void
}

// 内訳アイテムの種類に応じた日本語ラベルを返す
function formatBreakdownLabel(item: ExpBreakdownItem): string {
  if (item.type === "play_time") {
    return `プレイ時間ボーナス (${formatPlayTime(item.minutes ?? 0)})`
  }

  if (item.type === "clear") {
    return "クリアボーナス"
  }

  return "タイマーボーナス"
}

export function ExpResultModal({ data, onClose }: ExpResultModalProps) {
  const [displayLevel, setDisplayLevel] = useState<number>(data.previous_level)
  const [displayPercentage, setDisplayPercentage] = useState<number>(
    data.previous_progress.percentage
  )
  const [displayExpText, setDisplayExpText] = useState<string>(
    `${data.previous_progress.current_exp} / ${data.previous_progress.required_exp} EXP`
  )
  const [disableTransition, setDisableTransition] = useState<boolean>(false)
  const [showLevelUpLogo, setShowLevelUpLogo] = useState<boolean>(false)
  const [showCloseButton, setShowCloseButton] = useState<boolean>(false)

  const leftCrackerRef = useRef<HTMLImageElement | null>(null)
  const rightCrackerRef = useRef<HTMLImageElement | null>(null)

  const totalEarnedExp = data.results.reduce((sum, item) => sum + item.exp, 0)

  // レベルアップ時に左右クラッカーの位置からクロス方向に紙吹雪を発射する
  function fireCrossConfetti() {
    const leftElement = leftCrackerRef.current
    const rightElement = rightCrackerRef.current
    if (!leftElement || !rightElement) {
      return
    }

    const leftBounds = leftElement.getBoundingClientRect()
    const rightBounds = rightElement.getBoundingClientRect()

    const commonOptions = {
      particleCount: 30,
      spread: 60,
      shapes: ["square" as const],
      flat: true,
      scalar: 1.2,
      colors: ["#f8b700", "#f83800", "#00b800", "#008888", "#fcbc20", "#f878f8"],
      disableForReducedMotion: true,
      zIndex: 1300,
    }

    confetti({
      ...commonOptions,
      angle: 45,
      origin: {
        x: (leftBounds.left + leftBounds.width / 2) / window.innerWidth,
        y: (leftBounds.top + leftBounds.height / 2) / window.innerHeight,
      },
    })

    confetti({
      ...commonOptions,
      angle: 135,
      origin: {
        x: (rightBounds.left + rightBounds.width / 2) / window.innerWidth,
        y: (rightBounds.top + rightBounds.height / 2) / window.innerHeight,
      },
    })
  }

  useEffect(() => {
    const timers: number[] = []
    let isCancelled = false

    function schedule(callback: () => void, delayMs: number) {
      const id = window.setTimeout(() => {
        if (!isCancelled) {
          callback()
        }
      }, delayMs)
      timers.push(id)
    }

    // 1レベルずつバーを100%→0%と繰り返しながら最終到達レベルまでアニメーションする
    function animateStep(currentLevel: number) {
      if (currentLevel >= data.new_level) {
        setDisplayLevel(data.new_level)
        setDisplayExpText(
          `${data.new_progress.current_exp} / ${data.new_progress.required_exp} EXP`
        )
        setDisplayPercentage(data.new_progress.percentage)

        if (data.previous_level !== data.new_level) {
          schedule(() => {
            setShowLevelUpLogo(true)
            schedule(() => {
              fireCrossConfetti()
            }, CONFETTI_DELAY_MS)
            schedule(() => {
              setShowCloseButton(true)
            }, CLOSE_BUTTON_AFTER_LEVELUP_MS)
          }, BAR_TRANSITION_DURATION_MS)
        } else {
          schedule(() => {
            setShowCloseButton(true)
          }, BAR_TRANSITION_DURATION_MS)
        }
        return
      }

      // 現在のレベルバーを100%まで伸ばす
      setDisplayPercentage(100)

      schedule(() => {
        const nextLevel = currentLevel + 1
        setDisplayLevel(nextLevel)
        // バーを0%へ瞬時に戻すため一時的にtransitionを無効化する
        setDisableTransition(true)
        setDisplayPercentage(0)

        schedule(() => {
          setDisableTransition(false)
          animateStep(nextLevel)
        }, BAR_RESET_WAIT_MS)
      }, BAR_TRANSITION_DURATION_MS)
    }

    schedule(() => {
      animateStep(data.previous_level)
    }, INITIAL_ANIMATION_DELAY_MS)

    return () => {
      isCancelled = true
      timers.forEach((id) => window.clearTimeout(id))
    }
  }, [data])

  let barTransitionClass = "transition-[width] duration-[900ms] ease-[cubic-bezier(0.22,1,0.36,1)]"
  if (disableTransition) {
    barTransitionClass = "transition-none"
  }

  let posterContent = (
    <div className="flex h-[84px] w-[60px] items-center justify-center rounded-md border border-white/10 bg-slate-900/60 text-slate-500">
      <span className="material-symbols-outlined">sports_esports</span>
    </div>
  )
  if (data.game_image_url) {
    posterContent = (
      <img
        src={data.game_image_url}
        alt={data.game_title}
        className="h-[84px] w-[60px] rounded-md object-cover shadow-lg"
      />
    )
  }

  let breakdownContent = (
    <li className="flex items-center justify-between gap-4 text-slate-300">
      <span>プレイ時間ボーナス (0分)</span>
      <strong className="shrink-0 text-amber-400">+ 0 EXP</strong>
    </li>
  )
  if (data.results.length > 0) {
    breakdownContent = (
      <>
        {data.results.map((item, index) => (
          <li
            key={`${item.type}-${index}`}
            className="flex items-center justify-between gap-4 border-b border-dashed border-slate-400/15 pb-2.5 text-slate-300 last:border-b-0 last:pb-0"
          >
            <span>{formatBreakdownLabel(item)}</span>
            <strong className="shrink-0 text-amber-400">+ {item.exp} EXP</strong>
          </li>
        ))}
      </>
    )
  }

  return (
    <div className="animate-overlay-in fixed inset-0 z-[1100] grid place-items-center bg-slate-950/80 p-4">
      <div className="relative w-full max-w-[26rem]">
        {/* レベルアップ時にモーダル上部へ飛び出すロゴと左右クラッカー */}
        {showLevelUpLogo && (
          <div className="pointer-events-none absolute -top-[90px] right-0 left-0 z-[1200] flex h-[90px] items-center justify-center">
            <img
              ref={leftCrackerRef}
              src="/images/exp_results/cracker.png"
              alt=""
              className="pixelated animate-cracker-left absolute top-1/2 -left-[12%] z-[1201] h-[90px] w-[90px] drop-shadow-[0_4px_8px_rgba(0,0,0,0.6)]"
            />
            <img
              src="/images/exp_results/levelup.png"
              alt="レベルアップ！"
              className="pixelated animate-stamp-in z-10 h-auto w-3/4 drop-shadow-[0_8px_16px_rgba(0,0,0,0.8)]"
            />
            <img
              ref={rightCrackerRef}
              src="/images/exp_results/cracker.png"
              alt=""
              className="pixelated animate-cracker-right absolute top-1/2 -right-[12%] z-[1201] h-[90px] w-[90px] drop-shadow-[0_4px_8px_rgba(0,0,0,0.6)]"
            />
          </div>
        )}

        <section
          role="dialog"
          aria-modal="true"
          aria-labelledby="exp-result-title"
          className="animate-modal-in w-full rounded-[18px] border border-cyan-300/55 bg-gradient-to-br from-slate-800 to-slate-900 p-6 text-center text-slate-50 shadow-[0_0_35px_rgba(34,211,238,0.2)] sm:p-8"
        >
          <h2
            id="exp-result-title"
            className="mb-5 text-2xl font-extrabold tracking-widest text-cyan-300 drop-shadow-[0_0_16px_rgba(34,211,238,0.35)]"
          >
            冒 険 の 成 果
          </h2>

          {/* 対象ゲームのポスターとタイトル */}
          <div className="mb-5 flex flex-col items-center gap-3">
            {posterContent}
            <p className="text-sm font-semibold text-slate-200">{data.game_title}</p>
          </div>

          <div className="my-4 h-px w-full bg-slate-400/20" />

          <h3 className="mb-3 text-left text-xs font-bold text-slate-400">
            【 獲得経験値 】
          </h3>

          <ul className="space-y-2.5 text-sm">{breakdownContent}</ul>

          <div className="my-4 h-px w-full bg-slate-400/20" />

          <p className="mb-6 flex items-center justify-end gap-2 text-base font-bold text-slate-50">
            <span>計：</span>
            <strong className="text-xl text-amber-400">+ {totalEarnedExp} EXP</strong>
          </p>

          {/* レベル・経験値ゲージ */}
          <div className="mb-6 rounded-xl border border-slate-400/15 bg-slate-900/65 p-3.5">
            <div className="mb-2 flex items-center justify-between gap-3 text-xs text-slate-300">
              <span className="font-bold text-indigo-300">Lv. {displayLevel}</span>
              <span>{displayExpText}</span>
            </div>
            <div
              role="progressbar"
              aria-valuemin={0}
              aria-valuemax={100}
              aria-valuenow={displayPercentage}
              className="h-3 overflow-hidden rounded-full bg-slate-950/80 shadow-inner"
            >
              <div
                className={`h-full rounded-full bg-gradient-to-r from-cyan-500 to-violet-500 shadow-[0_0_12px_rgba(34,211,238,0.55)] ${barTransitionClass}`}
                style={{ width: `${displayPercentage}%` }}
              />
            </div>
          </div>

          {showCloseButton && (
            <button
              type="button"
              onClick={onClose}
              className="mx-auto block min-w-[8rem] rounded-lg border border-slate-400/35 bg-slate-700/80 px-5 py-2 text-sm font-bold text-slate-200 transition hover:border-cyan-300 hover:bg-slate-600"
            >
              閉じる
            </button>
          )}
        </section>
      </div>
    </div>
  )
}
