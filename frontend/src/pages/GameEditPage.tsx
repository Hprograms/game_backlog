import { useEffect, useState } from "react"
import { useNavigate, useParams } from "react-router-dom"
import { useAuth } from "@clerk/clerk-react"
import { useCurrentUser } from "../app/providers/CurrentUserProvider"
import { useRewardModals } from "../app/providers/RewardModalProvider"
import { FlashAlert } from "../components/ui/FlashAlert"
import { LoadingSpinner } from "../components/ui/LoadingSpinner"
import { fetchGame, updateGame } from "../features/games/api/gamesApi"
import { GameForm } from "../features/games/components/GameForm"
import type { GameFormValues } from "../features/games/types/gameForm"
import { ApiError } from "../lib/apiClient"
import { getCachedGame, upsertCachedGame } from "../lib/pageCache"
import type { GameItem } from "../types/models"

// 既存ゲームのステータス・プレイ記録・メモを編集する画面

// GameItemをフォームの初期値オブジェクトへ変換する
function mapGameToFormValues(game: GameItem): GameFormValues {
  let hoursText = ""
  if (game.play_time_hours !== null) {
    hoursText = String(game.play_time_hours)
  }

  let minutesText = ""
  if (game.play_time_minutes !== null) {
    minutesText = String(game.play_time_minutes)
  }

  let igdbRatingText = ""
  if (game.igdb_rating !== null) {
    igdbRatingText = String(game.igdb_rating)
  }

  return {
    title: game.title,
    platform: game.platform || "",
    genre: game.genre || "",
    status: game.status,
    rating: game.rating,
    purchased_at: game.purchased_at || "",
    play_time_hours: hoursText,
    play_time_minutes: minutesText,
    started_at: game.started_at || "",
    finished_at: game.finished_at || "",
    memo: game.memo || "",
    igdb_rating: igdbRatingText,
    developer: game.developer || "",
    description: game.description || "",
    igdb_image_url: "",
    image_file: null,
  }
}

export function GameEditPage() {
  const { id } = useParams()
  const { getToken } = useAuth()
  const { setUser } = useCurrentUser()
  const { showRewards } = useRewardModals()
  const navigate = useNavigate()

  const initialGameId = Number(id)
  let initialCachedGame: GameItem | null = null
  if (Number.isInteger(initialGameId) && initialGameId > 0) {
    initialCachedGame = getCachedGame(initialGameId)
  }

  const [game, setGame] = useState<GameItem | null>(initialCachedGame)
  const [isLoading, setIsLoading] = useState<boolean>(initialCachedGame === null)
  const [loadError, setLoadError] = useState<string | null>(null)
  const [isSubmitting, setIsSubmitting] = useState<boolean>(false)
  const [submitErrors, setSubmitErrors] = useState<string[]>([])

  useEffect(() => {
    const gameId = Number(id)
    if (!Number.isInteger(gameId) || gameId <= 0) {
      setLoadError("不正なゲームIDです。")
      setIsLoading(false)
      return
    }

    // 詳細画面や一覧画面から遷移した場合はキャッシュを使って即座にフォームを表示する
    const cached = getCachedGame(gameId)
    if (cached) {
      setGame(cached)
      setIsLoading(false)
      return
    }

    let isCancelled = false

    async function loadGame() {
      setIsLoading(true)
      setLoadError(null)
      try {
        const fetched = await fetchGame(gameId, getToken)
        if (!isCancelled) {
          upsertCachedGame(fetched)
          setGame(fetched)
        }
      } catch (caughtError) {
        if (!isCancelled) {
          if (caughtError instanceof Error) {
            setLoadError(caughtError.message)
          } else {
            setLoadError("ゲーム情報の読み込みに失敗しました。")
          }
        }
      } finally {
        if (!isCancelled) {
          setIsLoading(false)
        }
      }
    }

    void loadGame()
    return () => {
      isCancelled = true
    }
  }, [id, getToken])

  async function handleUpdate(values: GameFormValues) {
    if (!game) {
      return
    }

    setIsSubmitting(true)
    setSubmitErrors([])

    try {
      const response = await updateGame(game.id, values, getToken)
      setUser(response.user)
      upsertCachedGame(response.game)

      showRewards({
        expResult: response.exp_result,
        unlockedTrophies: response.unlocked_trophies,
      })

      navigate(`/games/${response.game.id}`, {
        state: { notice: "ゲームを保存しました。" },
      })
    } catch (caughtError) {
      if (caughtError instanceof ApiError && caughtError.errors.length > 0) {
        setSubmitErrors(caughtError.errors)
      } else if (caughtError instanceof Error) {
        setSubmitErrors([caughtError.message])
      } else {
        setSubmitErrors(["ゲームの更新に失敗しました。"])
      }
    } finally {
      setIsSubmitting(false)
    }
  }

  if (isLoading) {
    return <LoadingSpinner message="編集データを読み込み中..." />
  }

  if (loadError || !game) {
    return (
      <div className="mx-auto max-w-lg">
        <FlashAlert
          variant="error"
          message={loadError || "ゲームが見つかりませんでした。"}
        />
      </div>
    )
  }

  return (
    <GameForm
      mode="edit"
      initialValues={mapGameToFormValues(game)}
      initialPreviewUrl={game.image_url}
      cancelTo={`/games/${game.id}`}
      isSubmitting={isSubmitting}
      errors={submitErrors}
      onSubmit={handleUpdate}
    />
  )
}
