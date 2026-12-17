import { useEffect, useState } from "react"
import { useAuth } from "@clerk/clerk-react"
import { FlashAlert } from "../components/ui/FlashAlert"
import { LoadingSpinner } from "../components/ui/LoadingSpinner"
import { fetchTrophies } from "../features/trophies/api/fetchTrophies"
import { TrophyCategorySection } from "../features/trophies/components/TrophyCategorySection"
import {
  getCachedTrophyCategories,
  setCachedTrophyCategories,
} from "../lib/pageCache"
import type { TrophyCategory } from "../types/models"

// 獲得済み・未獲得のトロフィーをカテゴリ別に一覧表示する画面

export function TrophiesPage() {
  const { getToken } = useAuth()
  // キャッシュがあれば即座に表示し、画面遷移時のローディングちらつきを防ぐ
  const initialCategories = getCachedTrophyCategories()
  const [categories, setCategories] = useState<TrophyCategory[]>(
    initialCategories || [],
  )
  const [isLoading, setIsLoading] = useState<boolean>(initialCategories === null)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    let isCancelled = false

    async function loadTrophies() {
      const hasCache = getCachedTrophyCategories() !== null
      if (!hasCache) {
        setIsLoading(true)
      }
      setError(null)
      try {
        const fetchedCategories = await fetchTrophies(getToken)
        if (!isCancelled) {
          setCachedTrophyCategories(fetchedCategories)
          setCategories(fetchedCategories)
        }
      } catch (caughtError) {
        if (!isCancelled) {
          if (caughtError instanceof Error) {
            setError(caughtError.message)
          } else {
            setError("トロフィー一覧の読み込みに失敗しました。")
          }
        }
      } finally {
        if (!isCancelled) {
          setIsLoading(false)
        }
      }
    }

    void loadTrophies()
    return () => {
      isCancelled = true
    }
  }, [getToken])

  if (isLoading) {
    return <LoadingSpinner message="トロフィーを読み込み中..." />
  }

  return (
    <div className="py-4 text-slate-200">
      {error && <FlashAlert variant="error" message={error} />}

      <header className="mb-10 flex items-center gap-6 rounded-2xl border border-slate-400/20 bg-gradient-to-r from-slate-800/95 to-slate-900/95 px-6 py-7 sm:px-10">
        <img
          src="/images/trophies/trophy.png"
          alt=""
          className="pixelated h-14 w-14 object-contain drop-shadow-[0_0_22px_rgba(251,191,36,0.55)]"
        />
        <div>
          <p className="mb-1 text-xs font-bold tracking-[0.2em] text-cyan-400">
            ACHIEVEMENT COLLECTION
          </p>
          <h1 className="text-2xl font-extrabold text-slate-50 sm:text-3xl">
            トロフィー一覧
          </h1>
          <p className="mt-1 text-sm text-slate-400">
            冒険の記録と、これから手にする栄誉。
          </p>
        </div>
      </header>

      {categories.map((category) => (
        <TrophyCategorySection key={category.id} category={category} />
      ))}
    </div>
  )
}
