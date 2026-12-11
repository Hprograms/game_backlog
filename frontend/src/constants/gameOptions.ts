// アプリ全体で共通利用するゲームのステータス・プラットフォーム・ジャンル定数

export const GAME_STATUS_BACKLOG = "未着手" as const
export const GAME_STATUS_PLAYING = "プレイ中" as const
export const GAME_STATUS_CLEARED = "クリア済" as const

export const GAME_STATUSES = [
  GAME_STATUS_BACKLOG,
  GAME_STATUS_PLAYING,
  GAME_STATUS_CLEARED,
] as const

export type GameStatus = (typeof GAME_STATUSES)[number]

export const GAME_PLATFORMS = [
  "Switch",
  "PS5",
  "PS4",
  "Xbox",
  "PC",
  "その他",
] as const

export const GAME_GENRES = [
  "RPG",
  "アクション",
  "アドベンチャー",
  "シミュレーション",
  "スポーツ",
  "その他",
] as const

export const MAX_USER_NAME_LENGTH = 15
