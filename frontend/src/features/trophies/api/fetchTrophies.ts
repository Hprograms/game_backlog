import { apiRequest, type TokenGetter } from "../../../lib/apiClient"
import type { TrophyCategory } from "../../../types/models"

interface FetchTrophiesResponse {
  categories: TrophyCategory[]
}

// カテゴリ別のトロフィー一覧とユーザーの獲得状況をRails APIから取得する
export async function fetchTrophies(
  getToken: TokenGetter
): Promise<TrophyCategory[]> {
  const response = await apiRequest<FetchTrophiesResponse>("/api/v1/trophies", {
    method: "GET",
    getToken: getToken,
  })
  return response.categories
}
