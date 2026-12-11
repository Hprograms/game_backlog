import { apiRequest, type TokenGetter } from "../../../lib/apiClient"
import type { UserProfile } from "../../../types/models"

export interface UpdateProfileResponse {
  user: UserProfile
  message: string
}

// ユーザーの勇者名（name）をRails APIへ送信して更新する
export async function updateProfile(
  name: string,
  getToken: TokenGetter
): Promise<UpdateProfileResponse> {
  return apiRequest<UpdateProfileResponse>("/api/v1/profile", {
    method: "PATCH",
    body: { user: { name } },
    getToken: getToken,
  })
}
