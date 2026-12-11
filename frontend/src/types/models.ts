import type { GameStatus } from "../constants/gameOptions"

// Rails JSON APIとやり取りする主要データの型定義

export interface LevelProgress {
  percentage: number
  current_exp: number
  required_exp: number
  remaining_exp: number
}

export interface UserProfile {
  id: number
  name: string | null
  email: string
  level: number
  exp: number
  level_progress: LevelProgress
}

export interface GameItem {
  id: number
  title: string
  platform: string | null
  genre: string | null
  status: GameStatus
  rating: number | null
  memo: string | null
  purchased_at: string | null
  started_at: string | null
  finished_at: string | null
  play_time: number | null
  play_time_hours: number | null
  play_time_minutes: number | null
  developer: string | null
  description: string | null
  igdb_rating: number | null
  image_url: string | null
  created_at: string
  updated_at: string
}

export interface GameStats {
  total_count: number
  unplayed_count: number
  playing_count: number
  cleared_count: number
  clear_rate: number
}

export interface ExpBreakdownItem {
  type: "play_time" | "clear" | "timer_bonus"
  minutes?: number
  exp: number
}

export interface ExpResultData {
  game_id: number
  game_title: string
  game_image_url: string | null
  previous_level: number
  previous_exp: number
  previous_progress: LevelProgress
  new_level: number
  new_exp: number
  new_progress: LevelProgress
  results: ExpBreakdownItem[]
}

export interface UnlockedTrophy {
  id: number
  code: string
  name: string
  description: string
  image_path: string
}

export interface TrophyItem {
  id: number
  code: string
  name: string
  description: string
  image_path: string
  unlocked: boolean
  unlocked_at: string | null
}

export interface TrophyCategory {
  id: string
  title: string
  unlocked_count: number
  total_count: number
  trophies: TrophyItem[]
}

export type ActivityActionType =
  | "started"
  | "cleared"
  | "reviewed"
  | "level_up"
  | "trophy_unlocked"

export interface ActivityItem {
  id: number
  action_type: ActivityActionType
  game_id: number
  game_title: string
  occurred_at: string
}
