import { useState } from "react"
import { useNavigate } from "react-router-dom"
import { useAuth } from "@clerk/clerk-react"
import { useCurrentUser } from "../app/providers/CurrentUserProvider"
import { useRewardModals } from "../app/providers/RewardModalProvider"
import { createGame } from "../features/games/api/gamesApi"
import {
  createEmptyGameFormValues,
  GameForm,
} from "../features/games/components/GameForm"
import type { GameFormValues } from "../features/games/types/gameForm"
import { ApiError } from "../lib/apiClient"
import { upsertCachedGame } from "../lib/pageCache"

// 新しいゲームを登録する画面

export function GameCreatePage() {
  const { getToken } = useAuth()
  const { setUser } = useCurrentUser()
  const { showRewards } = useRewardModals()
  const navigate = useNavigate()

  const [isSubmitting, setIsSubmitting] = useState<boolean>(false)
  const [errors, setErrors] = useState<string[]>([])

  async function handleCreate(values: GameFormValues) {
    setIsSubmitting(true)
    setErrors([])

    try {
      const response = await createGame(values, getToken)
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
        setErrors(caughtError.errors)
      } else if (caughtError instanceof Error) {
        setErrors([caughtError.message])
      } else {
        setErrors(["ゲームの保存に失敗しました。"])
      }
    } finally {
      setIsSubmitting(false)
    }
  }

  return (
    <GameForm
      mode="create"
      initialValues={createEmptyGameFormValues()}
      initialPreviewUrl={null}
      cancelTo="/games"
      isSubmitting={isSubmitting}
      errors={errors}
      onSubmit={handleCreate}
    />
  )
}
