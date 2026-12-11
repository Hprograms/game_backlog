import { apiRequest, type TokenGetter } from "../../../lib/apiClient"
import type { UserProfile } from "../../../types/models"

interface FetchCurrentUserResponse {
  user: UserProfile
}

// ログイン中ユーザー自身のプロフィールとレベル情報をRails APIから取得する
export async function fetchCurrentUser(getToken: TokenGetter): Promise<UserProfile> {
  const response = await apiRequest<FetchCurrentUserResponse>("/api/v1/me", {
    method: "GET",
    getToken: getToken,
  })
  return response.user
}
