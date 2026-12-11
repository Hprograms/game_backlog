import type { GameStatus } from "../../../constants/gameOptions"

// ゲーム登録・編集フォームおよびIGDB検索候補で使用する型定義

export interface IgdbSearchResult {
  name: string
  image: string | null
  platforms: string[]
  genres: string[]
  igdb_rating: number | null
  developer: string | null
  description: string
}

export interface GameFormValues {
  title: string
  platform: string
  genre: string
  status: GameStatus
  rating: number | null
  purchased_at: string
  play_time_hours: string
  play_time_minutes: string
  started_at: string
  finished_at: string
  memo: string
  igdb_rating: string
  developer: string
  description: string
  igdb_image_url: string
  image_file: File | null
}
