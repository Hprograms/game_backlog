import { apiRequest, type TokenGetter } from "../../../lib/apiClient"
import type {
  ExpResultData,
  GameItem,
  GameStats,
  UnlockedTrophy,
  UserProfile,
} from "../../../types/models"
import type { GameFormValues, IgdbSearchResult } from "../types/gameForm"

// ゲーム関連のRails JSON APIを呼び出す関数群

export interface FetchGamesResponse {
  games: GameItem[]
  stats: GameStats
}

export interface FetchGameResponse {
  game: GameItem
}

export interface SaveGameResponse {
  game: GameItem
  user: UserProfile
  exp_result: ExpResultData | null
  unlocked_trophies: UnlockedTrophy[]
}

interface SearchGamesResponse {
  results: IgdbSearchResult[]
}

// フォーム入力値をmultipart/form-data形式へ詰め替える（画像ファイル送信に対応するため）
function buildGameFormData(values: GameFormValues): FormData {
  const formData = new FormData()
  formData.append("game[title]", values.title)
  formData.append("game[platform]", values.platform)
  formData.append("game[genre]", values.genre)
  formData.append("game[status]", values.status)
  formData.append("game[purchased_at]", values.purchased_at)
  formData.append("game[play_time_hours]", values.play_time_hours)
  formData.append("game[play_time_minutes]", values.play_time_minutes)
  formData.append("game[started_at]", values.started_at)
  formData.append("game[finished_at]", values.finished_at)
  formData.append("game[memo]", values.memo)
  formData.append("game[igdb_rating]", values.igdb_rating)
  formData.append("game[developer]", values.developer)
  formData.append("game[description]", values.description)

  if (values.rating !== null) {
    formData.append("game[rating]", String(values.rating))
  } else {
    formData.append("game[rating]", "")
  }

  if (values.image_file) {
    formData.append("game[image]", values.image_file)
  }

  if (values.igdb_image_url) {
    formData.append("igdb_image_url", values.igdb_image_url)
  }

  return formData
}

// ゲーム一覧とステータス統計を取得する
export async function fetchGames(
  status: string,
  getToken: TokenGetter
): Promise<FetchGamesResponse> {
  let path = "/api/v1/games"
  if (status) {
    const query = new URLSearchParams({ status })
    path = `/api/v1/games?${query.toString()}`
  }

  return apiRequest<FetchGamesResponse>(path, {
    method: "GET",
    getToken: getToken,
  })
}

// ゲーム1件の詳細情報を取得する
export async function fetchGame(
  gameId: number,
  getToken: TokenGetter
): Promise<GameItem> {
  const response = await apiRequest<FetchGameResponse>(`/api/v1/games/${gameId}`, {
    method: "GET",
    getToken: getToken,
  })
  return response.game
}

// ゲームを新規登録する
export async function createGame(
  values: GameFormValues,
  getToken: TokenGetter
): Promise<SaveGameResponse> {
  return apiRequest<SaveGameResponse>("/api/v1/games", {
    method: "POST",
    formData: buildGameFormData(values),
    getToken: getToken,
  })
}

// 既存ゲームを更新する
export async function updateGame(
  gameId: number,
  values: GameFormValues,
  getToken: TokenGetter
): Promise<SaveGameResponse> {
  return apiRequest<SaveGameResponse>(`/api/v1/games/${gameId}`, {
    method: "PATCH",
    formData: buildGameFormData(values),
    getToken: getToken,
  })
}

// ゲームを削除する
export async function deleteGame(
  gameId: number,
  getToken: TokenGetter
): Promise<void> {
  await apiRequest<void>(`/api/v1/games/${gameId}`, {
    method: "DELETE",
    getToken: getToken,
  })
}

// タイトル文字列でIGDBのゲーム候補を検索する
export async function searchIgdbGames(
  query: string,
  getToken: TokenGetter,
  signal?: AbortSignal
): Promise<IgdbSearchResult[]> {
  const params = new URLSearchParams({ query })
  const response = await apiRequest<SearchGamesResponse>(
    `/api/v1/games/search?${params.toString()}`,
    {
      method: "GET",
      getToken: getToken,
      signal: signal,
    }
  )
  return response.results
}
