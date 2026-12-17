import { useCallback, useEffect, useMemo, useRef, useState } from "react"
import { Link, useLocation, useSearchParams } from "react-router-dom"
import { useAuth } from "@clerk/clerk-react"
import { useTimer } from "../app/providers/TimerProvider"
import { FlashAlert } from "../components/ui/FlashAlert"
import { LoadingSpinner } from "../components/ui/LoadingSpinner"
import { GAME_STATUSES } from "../constants/gameOptions"
import { deleteGame, fetchGames } from "../features/games/api/gamesApi"
import { GameCard } from "../features/games/components/GameCard"
import { GameStatsPanel } from "../features/games/components/GameStatsPanel"
import {
  getCachedGamesList,
  removeCachedGame,
  setCachedGamesList,
} from "../lib/pageCache"
import type { GameItem, GameStats } from "../types/models"

// 登録済みゲームの棚一覧・ステータス絞り込み・統計HUDを表示するメイン画面

interface GamesPageLocationState {
  notice?: string
}

const EMPTY_STATS: GameStats = {
  total_count: 0,
  unplayed_count: 0,
  playing_count: 0,
  cleared_count: 0,
  clear_rate: 0,
}

export function GamesPage() {
  const { getToken } = useAuth()
  const { activeGameId, lastSavedRevision, startTimer } = useTimer()
  const [searchParams, setSearchParams] = useSearchParams()
  const location = useLocation()

  // キャッシュがあれば即座に表示し、画面遷移・キャンセル戻り時のローディングちらつきを防ぐ
  const initialCache = getCachedGamesList()
  let initialGames: GameItem[] = []
  let initialStats: GameStats = EMPTY_STATS
  let initialLoading = true
  if (initialCache) {
    initialGames = initialCache.games
    initialStats = initialCache.stats
    initialLoading = false
  }

  const locationState = location.state as GamesPageLocationState | null
  const [notice, setNotice] = useState<string | null>(locationState?.notice || null)
  const [error, setError] = useState<string | null>(null)
  // タブ切り替え時にローディングで画面がちらつかないよう、全件を保持してクライアント側で絞り込む
  const [allGames, setAllGames] = useState<GameItem[]>(initialGames)
  const [stats, setStats] = useState<GameStats>(initialStats)
  const [isInitialLoading, setIsInitialLoading] = useState<boolean>(initialLoading)
  const hasLoadedOnceRef = useRef<boolean>(initialCache !== null)

  const currentStatus = searchParams.get("status") || ""

  // 全ステータスのゲーム一覧と統計を取得する（キャッシュ済み・2回目以降は一覧を消さず静かに最新化する）
  const loadGames = useCallback(async () => {
    if (!hasLoadedOnceRef.current) {
      setIsInitialLoading(true)
    }
    setError(null)
    try {
      const response = await fetchGames("", getToken)
      setCachedGamesList(response.games, response.stats)
      setAllGames(response.games)
      setStats(response.stats)
      hasLoadedOnceRef.current = true
    } catch (caughtError) {
      if (caughtError instanceof Error) {
        setError(caughtError.message)
      } else {
        setError("ゲーム一覧の読み込みに失敗しました。")
      }
    } finally {
      setIsInitialLoading(false)
    }
  }, [getToken])

  // 初回表示時およびタイマー保存完了時にゲーム一覧を取得する（タブ切り替えでは再取得しない）
  useEffect(() => {
    void loadGames()
  }, [loadGames, lastSavedRevision])

  // 選択中のステータスタブに応じて表示対象を即座に絞り込む
  const filteredGames = useMemo(() => {
    if (!currentStatus) {
      return allGames
    }

    return allGames.filter((game) => game.status === currentStatus)
  }, [allGames, currentStatus])

  function handleChangeFilter(nextStatus: string) {
    if (nextStatus) {
      setSearchParams({ status: nextStatus })
    } else {
      setSearchParams({})
    }
  }

  function handleStartTimer(game: GameItem) {
    startTimer({
      gameId: game.id,
      gameTitle: game.title,
      gameImageUrl: game.image_url,
    })
  }

  async function handleDeleteGame(game: GameItem) {
    const confirmed = window.confirm("本当に削除しますか？")
    if (!confirmed) {
      return
    }

    try {
      await deleteGame(game.id, getToken)
      removeCachedGame(game.id)
      const updatedCache = getCachedGamesList()
      if (updatedCache) {
        setAllGames(updatedCache.games)
        setStats(updatedCache.stats)
      }
      setNotice("削除しました！")
      await loadGames()
    } catch (caughtError) {
      if (caughtError instanceof Error) {
        setError(caughtError.message)
      } else {
        setError("ゲームの削除に失敗しました。")
      }
    }
  }

  const filterTabs = [
    { label: "全て", value: "" },
    ...GAME_STATUSES.map((status) => ({ label: status, value: status })),
  ]

  let emptyMessage = "まだゲームが登録されていません"
  if (currentStatus) {
    emptyMessage = "条件に一致するゲームはありません"
  }

  let gamesListContent = (
    <div className="grid grid-cols-2 gap-4 sm:grid-cols-3 md:grid-cols-4 xl:grid-cols-6">
      {filteredGames.map((game) => (
        <GameCard
          key={game.id}
          game={game}
          isTimerActive={activeGameId === game.id}
          onStartTimer={handleStartTimer}
          onDelete={(target) => void handleDeleteGame(target)}
        />
      ))}
    </div>
  )

  if (isInitialLoading) {
    gamesListContent = <LoadingSpinner message="ゲーム棚を読み込み中..." />
  } else if (filteredGames.length === 0) {
    gamesListContent = (
      <div className="rounded-xl border border-white/10 bg-slate-800/85 px-6 py-16 text-center shadow-xl">
        <span className="material-symbols-outlined mb-3 text-6xl text-slate-500 opacity-50">
          inventory_2
        </span>
        <p className="mb-5 text-sm text-slate-400">{emptyMessage}</p>
        <Link
          to="/games/new"
          className="inline-flex items-center gap-2 rounded-lg bg-violet-600 px-5 py-2.5 text-sm font-semibold text-white transition hover:bg-violet-700"
        >
          最初のゲームを追加する
        </Link>
      </div>
    )
  }

  return (
    <div>
      {notice && (
        <FlashAlert
          variant="success"
          message={notice}
          onClose={() => setNotice(null)}
        />
      )}
      {error && (
        <FlashAlert variant="error" message={error} onClose={() => setError(null)} />
      )}

      <GameStatsPanel stats={stats} />

      {/* フィルタタブと新規追加ボタン */}
      <div className="mb-5 flex flex-wrap items-center justify-between gap-3">
        <div role="group" aria-label="ステータス絞り込み" className="flex flex-wrap gap-1">
          {filterTabs.map((tab) => {
            const isActive = currentStatus === tab.value
            let buttonClass = "text-slate-400 hover:bg-white/5 hover:text-slate-100"
            if (isActive) {
              buttonClass =
                "bg-cyan-400/10 text-cyan-400 ring-1 ring-inset ring-cyan-400/30"
            }

            return (
              <button
                key={tab.label}
                type="button"
                onClick={() => handleChangeFilter(tab.value)}
                className={`rounded-lg px-4 py-2 text-sm font-semibold transition ${buttonClass}`}
              >
                {tab.label}
              </button>
            )
          })}
        </div>

        <Link
          to="/games/new"
          className="inline-flex items-center gap-1.5 rounded-lg bg-violet-600 px-5 py-2.5 text-sm font-semibold text-white shadow-[0_4px_15px_rgba(124,58,237,0.4)] transition hover:-translate-y-0.5 hover:bg-violet-700"
        >
          <span className="material-symbols-outlined text-xl">add</span>
          <span>新規追加</span>
        </Link>
      </div>

      {/* ゲーム棚リスト */}
      {gamesListContent}
    </div>
  )
}
