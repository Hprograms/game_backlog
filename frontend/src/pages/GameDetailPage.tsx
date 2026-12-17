import { useEffect, useState } from "react"
import { Link, useLocation, useNavigate, useParams } from "react-router-dom"
import { useAuth } from "@clerk/clerk-react"
import { FlashAlert } from "../components/ui/FlashAlert"
import { LoadingSpinner } from "../components/ui/LoadingSpinner"
import {
  GAME_STATUS_CLEARED,
  GAME_STATUS_PLAYING,
  type GameStatus,
} from "../constants/gameOptions"
import { deleteGame, fetchGame } from "../features/games/api/gamesApi"
import { formatDotDate } from "../lib/formatDate"
import { formatPlayTime } from "../lib/formatPlayTime"
import {
  getCachedGame,
  removeCachedGame,
  upsertCachedGame,
} from "../lib/pageCache"
import type { GameItem } from "../types/models"

// ゲーム1本分の詳細情報・あらすじ・マイレコードを表示する詳細画面

interface GameDetailLocationState {
  notice?: string
}

const STAR_INDEXES = [0, 1, 2, 3, 4] as const

// ステータスバッジの配色クラスを返す
function getStatusBadgeClass(status: GameStatus): string {
  if (status === GAME_STATUS_PLAYING) {
    return "bg-cyan-400/15 text-cyan-300"
  }

  if (status === GAME_STATUS_CLEARED) {
    return "bg-emerald-500/15 text-emerald-300"
  }

  return "bg-slate-400/15 text-slate-200"
}

export function GameDetailPage() {
  const { id } = useParams()
  const { getToken } = useAuth()
  const navigate = useNavigate()
  const location = useLocation()

  const initialGameId = Number(id)
  let initialCachedGame: GameItem | null = null
  if (Number.isInteger(initialGameId) && initialGameId > 0) {
    initialCachedGame = getCachedGame(initialGameId)
  }

  const locationState = location.state as GameDetailLocationState | null
  const [notice, setNotice] = useState<string | null>(locationState?.notice || null)
  const [game, setGame] = useState<GameItem | null>(initialCachedGame)
  const [error, setError] = useState<string | null>(null)
  const [isLoading, setIsLoading] = useState<boolean>(initialCachedGame === null)

  useEffect(() => {
    const gameId = Number(id)
    if (!Number.isInteger(gameId) || gameId <= 0) {
      setError("不正なゲームIDです。")
      setIsLoading(false)
      return
    }

    let isCancelled = false
    const cached = getCachedGame(gameId)
    if (cached) {
      setGame(cached)
      setIsLoading(false)
    } else {
      setIsLoading(true)
    }

    async function loadDetail() {
      setError(null)
      try {
        const fetchedGame = await fetchGame(gameId, getToken)
        if (!isCancelled) {
          upsertCachedGame(fetchedGame)
          setGame(fetchedGame)
        }
      } catch (caughtError) {
        if (!isCancelled && !cached) {
          if (caughtError instanceof Error) {
            setError(caughtError.message)
          } else {
            setError("ゲーム詳細の読み込みに失敗しました。")
          }
        }
      } finally {
        if (!isCancelled) {
          setIsLoading(false)
        }
      }
    }

    void loadDetail()
    return () => {
      isCancelled = true
    }
  }, [id, getToken])

  async function handleDelete() {
    if (!game) {
      return
    }

    const confirmed = window.confirm("このゲームを削除しますか？")
    if (!confirmed) {
      return
    }

    try {
      await deleteGame(game.id, getToken)
      removeCachedGame(game.id)
      navigate("/games", { replace: true, state: { notice: "削除しました！" } })
    } catch (caughtError) {
      if (caughtError instanceof Error) {
        setError(caughtError.message)
      } else {
        setError("削除に失敗しました。")
      }
    }
  }

  if (isLoading) {
    return <LoadingSpinner message="ゲーム情報を読み込み中..." />
  }

  if (error || !game) {
    return (
      <div className="mx-auto max-w-lg text-center">
        <FlashAlert
          variant="error"
          message={error || "ゲームが見つかりませんでした。"}
        />
        <Link
          to="/games"
          className="inline-flex items-center gap-1 rounded-lg border border-slate-500/40 px-4 py-2 text-sm text-slate-200 hover:bg-white/5"
        >
          一覧へ戻る
        </Link>
      </div>
    )
  }

  let posterElement = (
    <div className="flex h-full flex-col items-center justify-center gap-3 text-slate-400">
      <span className="material-symbols-outlined text-5xl text-slate-500">
        sports_esports
      </span>
      <span className="text-sm">画像は未登録です</span>
    </div>
  )
  if (game.image_url) {
    posterElement = (
      <img
        src={game.image_url}
        alt={`${game.title}のパッケージ画像`}
        className="h-full w-full object-cover"
      />
    )
  }

  const ratingValue = game.rating ?? 0

  return (
    <div className="mx-auto max-w-[1120px]">
      {notice && (
        <FlashAlert
          variant="success"
          message={notice}
          onClose={() => setNotice(null)}
        />
      )}

      <article className="rounded-2xl border border-white/10 bg-slate-800/85 p-5 shadow-2xl backdrop-blur sm:p-10">
        <div className="grid grid-cols-1 items-start gap-8 md:grid-cols-[minmax(220px,300px)_minmax(0,1fr)]">
          {/* 左側：パッケージ画像と操作ボタン */}
          <aside className="mx-auto w-full max-w-[280px] md:max-w-none">
            <div className="aspect-[3/4] w-full overflow-hidden rounded-2xl border border-white/10 bg-slate-900/75">
              {posterElement}
            </div>

            <nav aria-label="ゲーム操作" className="mt-4 flex flex-wrap gap-2.5">
              <Link
                to="/games"
                className="inline-flex min-h-[42px] flex-1 items-center justify-center gap-1.5 rounded-lg border border-slate-400/25 bg-white/5 px-3 py-2 text-sm font-semibold text-slate-200 transition hover:border-cyan-400/50 hover:bg-cyan-400/10 hover:text-cyan-300"
              >
                <span className="material-symbols-outlined text-lg">arrow_back</span>
                <span>一覧</span>
              </Link>

              <Link
                to={`/games/${game.id}/edit`}
                className="inline-flex min-h-[42px] flex-1 items-center justify-center gap-1.5 rounded-lg border border-slate-400/25 bg-white/5 px-3 py-2 text-sm font-semibold text-slate-200 transition hover:border-cyan-400/50 hover:bg-cyan-400/10 hover:text-cyan-300"
              >
                <span className="material-symbols-outlined text-lg">edit</span>
                <span>編集</span>
              </Link>

              <button
                type="button"
                onClick={() => void handleDelete()}
                className="inline-flex min-h-[42px] flex-1 items-center justify-center gap-1.5 rounded-lg border border-slate-400/25 bg-white/5 px-3 py-2 text-sm font-semibold text-slate-200 transition hover:border-red-400/55 hover:bg-red-500/15 hover:text-red-300"
              >
                <span className="material-symbols-outlined text-lg">delete</span>
                <span>削除</span>
              </button>
            </nav>
          </aside>

          {/* 右側：タイトル・タグ・あらすじ・マイレコード */}
          <div className="min-w-0">
            <header className="mb-5">
              <h1 className="break-words text-2xl font-bold leading-tight text-slate-50 sm:text-4xl">
                {game.title}
              </h1>
              {game.developer && (
                <p className="mt-2 text-sm text-slate-400">{game.developer}</p>
              )}
            </header>

            <div className="mb-6 flex flex-wrap items-center gap-2.5">
              {game.platform && (
                <span className="inline-flex items-center gap-1.5 rounded-full border border-slate-400/20 bg-slate-900/55 px-3.5 py-1.5 text-xs text-slate-300">
                  <span className="material-symbols-outlined text-base text-cyan-300">
                    devices
                  </span>
                  {game.platform}
                </span>
              )}

              {game.genre && (
                <span className="inline-flex items-center gap-1.5 rounded-full border border-slate-400/20 bg-slate-900/55 px-3.5 py-1.5 text-xs text-slate-300">
                  <span className="material-symbols-outlined text-base text-cyan-300">
                    category
                  </span>
                  {game.genre}
                </span>
              )}

              {game.igdb_rating !== null && (
                <span className="inline-flex items-center gap-1.5 rounded-full border border-slate-400/20 bg-slate-900/55 px-3.5 py-1.5 text-xs text-slate-300">
                  <span className="material-symbols-outlined text-base text-amber-400">
                    star
                  </span>
                  IGDB Rating <strong className="text-slate-50">{game.igdb_rating}</strong>
                </span>
              )}
            </div>

            {game.description && (
              <section className="mt-6">
                <h2 className="mb-3 text-lg font-bold text-slate-100">あらすじ</h2>
                <div className="whitespace-pre-line rounded-xl border border-slate-400/15 bg-slate-900/60 p-4 text-sm leading-relaxed text-slate-300">
                  {game.description}
                </div>
              </section>
            )}

            <section className="mt-6">
              <h2 className="mb-3 text-lg font-bold text-slate-100">マイレコード</h2>

              <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                <div className="flex flex-col justify-center gap-2 rounded-xl border border-slate-400/15 bg-slate-900/50 p-4">
                  <span className="text-xs font-semibold text-slate-400">ステータス</span>
                  <span
                    className={`inline-flex w-fit rounded-full px-3 py-1 text-sm font-semibold ${getStatusBadgeClass(game.status)}`}
                  >
                    {game.status}
                  </span>
                </div>

                <div className="flex flex-col justify-center gap-2 rounded-xl border border-slate-400/15 bg-slate-900/50 p-4">
                  <span className="text-xs font-semibold text-slate-400">自分の評価</span>
                  <div className="flex items-center gap-0.5">
                    {STAR_INDEXES.map((starIndex) => {
                      let starColorClass = "text-slate-600"
                      if (starIndex < ratingValue) {
                        starColorClass = "text-amber-400"
                      }
                      return (
                        <span
                          key={starIndex}
                          aria-hidden="true"
                          className={`material-symbols-outlined text-xl ${starColorClass}`}
                        >
                          star
                        </span>
                      )
                    })}
                    {game.rating === null && (
                      <span className="ml-2 text-xs text-slate-400">未評価</span>
                    )}
                  </div>
                </div>

                <div className="flex flex-col justify-center gap-2 rounded-xl border border-slate-400/15 bg-slate-900/50 p-4">
                  <span className="text-xs font-semibold text-slate-400">購入日</span>
                  <span className="text-sm text-slate-100">
                    {formatDotDate(game.purchased_at)}
                  </span>
                </div>

                <div className="flex flex-col justify-center gap-2 rounded-xl border border-slate-400/15 bg-slate-900/50 p-4">
                  <span className="text-xs font-semibold text-slate-400">プレイ期間</span>
                  <span className="text-sm text-slate-100">
                    {formatDotDate(game.started_at)} 〜 {formatDotDate(game.finished_at)}
                  </span>
                </div>

                <div className="flex flex-col justify-center gap-2 rounded-xl border border-slate-400/15 bg-slate-900/50 p-4">
                  <span className="text-xs font-semibold text-slate-400">総プレイ時間</span>
                  <span className="text-sm font-semibold text-slate-100">
                    {formatPlayTime(game.play_time)}
                  </span>
                </div>

                {game.memo && (
                  <div className="flex flex-col justify-center gap-2 rounded-xl border border-slate-400/15 bg-slate-900/50 p-4 sm:col-span-2">
                    <span className="text-xs font-semibold text-slate-400">メモ</span>
                    <div className="whitespace-pre-line text-sm leading-relaxed text-slate-300">
                      {game.memo}
                    </div>
                  </div>
                )}
              </div>
            </section>
          </div>
        </div>
      </article>
    </div>
  )
}
