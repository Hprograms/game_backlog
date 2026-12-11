import { apiRequest, type TokenGetter } from "../../../lib/apiClient"
import type { ActivityItem } from "../../../types/models"

export interface FetchActivitiesResponse {
  activities: ActivityItem[]
  page: number
  next_page: number | null
}

// 冒険の書（アクティブログ）をページ指定でRails APIから取得する
export async function fetchActivities(
  page: number,
  getToken: TokenGetter
): Promise<FetchActivitiesResponse> {
  const params = new URLSearchParams({ page: String(page) })
  return apiRequest<FetchActivitiesResponse>(
    `/api/v1/activities?${params.toString()}`,
    {
      method: "GET",
      getToken: getToken,
    }
  )
}
