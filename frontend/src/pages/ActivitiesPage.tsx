import { useEffect, useState } from "react"
import { useAuth } from "@clerk/clerk-react"
import { useCurrentUser } from "../app/providers/CurrentUserProvider"
import { FlashAlert } from "../components/ui/FlashAlert"
import { LoadingSpinner } from "../components/ui/LoadingSpinner"
import { fetchActivities } from "../features/activities/api/fetchActivities"
import { ActivityCard } from "../features/activities/components/ActivityCard"
import {
  getCachedActivitiesPage,
  setCachedActivitiesPage,
} from "../lib/pageCache"
import type { ActivityItem } from "../types/models"

// ユーザーのプレイ開始・クリア・レベルアップ履歴を時系列で表示する「冒険の書」画面

export function ActivitiesPage() {
  const { getToken } = useAuth()
  const { user } = useCurrentUser()

  // キャッシュがあれば即座に表示し、画面遷移時のローディングちらつきを防ぐ
  const initialCache = getCachedActivitiesPage()
  let initialActivities: ActivityItem[] = []
  let initialNextPage: number | null = null
  let initialLoading = true
  if (initialCache) {
    initialActivities = initialCache.activities
    initialNextPage = initialCache.nextPage
    initialLoading = false
  }

  const [activities, setActivities] = useState<ActivityItem[]>(initialActivities)
  const [nextPage, setNextPage] = useState<number | null>(initialNextPage)
  const [isLoading, setIsLoading] = useState<boolean>(initialLoading)
  const [isLoadingMore, setIsLoadingMore] = useState<boolean>(false)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    let isCancelled = false

    async function loadInitialActivities() {
      const hasCache = getCachedActivitiesPage() !== null
      if (!hasCache) {
        setIsLoading(true)
      }
      setError(null)
      try {
        const response = await fetchActivities(1, getToken)
        if (!isCancelled) {
          setCachedActivitiesPage(response.activities, response.next_page)
          setActivities(response.activities)
          setNextPage(response.next_page)
        }
      } catch (caughtError) {
        if (!isCancelled) {
          if (caughtError instanceof Error) {
            setError(caughtError.message)
          } else {
            setError("冒険の書の読み込みに失敗しました。")
          }
        }
      } finally {
        if (!isCancelled) {
          setIsLoading(false)
        }
      }
    }

    void loadInitialActivities()
    return () => {
      isCancelled = true
    }
  }, [getToken])

  async function handleLoadMore() {
    if (nextPage === null || isLoadingMore) {
      return
    }

    setIsLoadingMore(true)
    setError(null)
    try {
      const response = await fetchActivities(nextPage, getToken)
      setActivities((previous) => [...previous, ...response.activities])
      setNextPage(response.next_page)
    } catch (caughtError) {
      if (caughtError instanceof Error) {
        setError(caughtError.message)
      } else {
        setError("つづきの読み込みに失敗しました。")
      }
    } finally {
      setIsLoadingMore(false)
    }
  }

  const heroName = user?.name || "名もなき勇者"

  let loadMoreButtonLabel = "▼ ぼうけんのつづきをよむ"
  if (isLoadingMore) {
    loadMoreButtonLabel = "よみこみちゅう..."
  }

  return (
    <section className="mx-auto max-w-[56rem]">
      <h1 className="font-dot mb-7 text-center text-3xl font-extrabold tracking-widest text-slate-50 drop-shadow-[0_0_20px_rgba(103,232,249,0.3)] sm:text-5xl">
        冒険の書
      </h1>

      {error && <FlashAlert variant="error" message={error} />}

      {isLoading && <LoadingSpinner message="冒険の書をひらいています..." />}

      {!isLoading && activities.length === 0 && (
        <p className="py-12 text-center text-sm text-slate-400">
          まだ ぼうけんの きろくが ありません。
        </p>
      )}

      {!isLoading && activities.length > 0 && (
        <div className="grid gap-3.5">
          {activities.map((activity) => (
            <ActivityCard
              key={activity.id}
              activity={activity}
              heroName={heroName}
            />
          ))}
        </div>
      )}

      {nextPage !== null && (
        <div className="my-6 flex justify-center">
          <button
            type="button"
            disabled={isLoadingMore}
            onClick={() => void handleLoadMore()}
            className="font-dot inline-flex min-h-[44px] items-center justify-center rounded-lg border border-slate-200/80 bg-slate-900/95 px-6 py-2.5 text-sm font-bold tracking-wider text-slate-200 shadow-[0_4px_0_rgba(2,6,23,0.85)] transition hover:border-cyan-300 hover:bg-slate-800 hover:text-cyan-300 disabled:opacity-60"
          >
            {loadMoreButtonLabel}
          </button>
        </div>
      )}
    </section>
  )
}
