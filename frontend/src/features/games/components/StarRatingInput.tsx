import { useState } from "react"

// 1〜5つ星のユーザー評価を選択できるインタラクティブ星評価コンポーネント

const STAR_VALUES = [1, 2, 3, 4, 5] as const

interface StarRatingInputProps {
  value: number | null
  onChange: (nextRating: number) => void
}

export function StarRatingInput({ value, onChange }: StarRatingInputProps) {
  const [hoveredStar, setHoveredStar] = useState<number | null>(null)

  let activeThreshold = 0
  if (hoveredStar !== null) {
    activeThreshold = hoveredStar
  } else if (value !== null) {
    activeThreshold = value
  }

  return (
    <div
      className="flex items-center gap-1"
      aria-label="ユーザー評価"
      onMouseLeave={() => setHoveredStar(null)}
    >
      {STAR_VALUES.map((starNumber) => {
        const isFilled = starNumber <= activeThreshold
        let colorClass = "text-slate-600"
        let fillVariation = "'FILL' 0"
        if (isFilled) {
          colorClass = "text-amber-400"
          fillVariation = "'FILL' 1"
        }

        return (
          <button
            key={starNumber}
            type="button"
            aria-label={`${starNumber}つ星`}
            onMouseEnter={() => setHoveredStar(starNumber)}
            onClick={() => onChange(starNumber)}
            style={{ fontVariationSettings: fillVariation }}
            className={`material-symbols-outlined cursor-pointer select-none border-0 bg-transparent p-0 text-[32px] transition hover:scale-110 active:scale-90 ${colorClass}`}
          >
            star
          </button>
        )
      })}
    </div>
  )
}
