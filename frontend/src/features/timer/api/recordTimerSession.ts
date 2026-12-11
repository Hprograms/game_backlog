import { apiRequest, type TokenGetter } from "../../../lib/apiClient"
import type {
  ExpResultData,
  GameItem,
  GameStats,
  UnlockedTrophy,
  UserProfile,
} from "../../../types/models"

export interface RecordTimerResponse {
  game: GameItem
  user: UserProfile
  stats: GameStats
  exp_result: ExpResultData | null
  unlocked_trophies: UnlockedTrophy[]
}

interface RecordTimerParams {
  gameId: number
  playTimeMinutes: number
  isCleared: boolean
  getToken: TokenGetter
}

// プレイタイマーの計測結果（分数・クリア有無）をRails APIへ送信して保存する
export async function recordTimerSession(
  params: RecordTimerParams
): Promise<RecordTimerResponse> {
  const payload: Record<string, unknown> = {
    play_time_minutes: params.playTimeMinutes,
  }

  if (params.isCleared) {
    payload.status = "cleared"
  }

  return apiRequest<RecordTimerResponse>(
    `/api/v1/games/${encodeURIComponent(String(params.gameId))}/timer_update`,
    {
      method: "POST",
      body: payload,
      getToken: params.getToken,
    }
  )
}
