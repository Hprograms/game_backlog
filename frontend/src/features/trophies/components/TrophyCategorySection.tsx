import { formatDotDate } from "../../../lib/formatDate"
import type { TrophyCategory } from "../../../types/models"

// トロフィー1カテゴリ分の見出し・獲得件数・トロフィーカード一覧を表示するコンポーネント

interface TrophyCategorySectionProps {
  category: TrophyCategory
}

export function TrophyCategorySection({ category }: TrophyCategorySectionProps) {
  return (
    <section
      aria-labelledby={`trophy-category-${category.id}`}
      className="mt-10"
    >
      <div className="mb-5 flex items-baseline justify-between border-b border-slate-400/20 pb-3">
        <h2
          id={`trophy-category-${category.id}`}
          className="text-xl font-bold text-slate-100"
        >
          {category.title}
        </h2>
        <span className="text-sm text-slate-400">
          {category.unlocked_count} / {category.total_count} 獲得
        </span>
      </div>

      <div className="grid grid-cols-1 gap-5 sm:grid-cols-2 lg:grid-cols-4">
        {category.trophies.map((trophy) => {
          let cardStateClass =
            "border-slate-600/40 grayscale opacity-50 hover:border-slate-400/60"
          let iconGlowClass = ""
          if (trophy.unlocked) {
            cardStateClass =
              "border-amber-400/50 shadow-[0_0_24px_rgba(251,191,36,0.09)] hover:-translate-y-1 hover:shadow-[0_12px_30px_rgba(251,191,36,0.14)]"
            iconGlowClass = "drop-shadow-[0_0_12px_rgba(251,191,36,0.65)]"
          }

          return (
            <article
              key={trophy.id}
              className={`flex min-h-[240px] flex-col items-center rounded-2xl border bg-gradient-to-br from-slate-800/95 to-slate-900/95 px-5 pt-6 pb-5 text-center transition duration-200 ${cardStateClass}`}
            >
              <img
                src={trophy.image_path}
                alt=""
                className={`pixelated mb-3.5 h-16 w-16 object-contain ${iconGlowClass}`}
              />
              <h3 className="mb-2 text-base font-bold leading-snug text-slate-50">
                {trophy.name}
              </h3>
              <p className="flex-1 text-sm leading-relaxed text-slate-400">
                {trophy.description}
              </p>

              {trophy.unlocked && trophy.unlocked_at && (
                <p className="mt-4 w-full border-t border-amber-400/20 pt-3 text-xs font-semibold text-amber-400">
                  {formatDotDate(trophy.unlocked_at)} 獲得
                </p>
              )}
            </article>
          )
        })}
      </div>
    </section>
  )
}
