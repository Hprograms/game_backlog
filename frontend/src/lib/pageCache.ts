import {
  GAME_STATUS_BACKLOG,
  GAME_STATUS_CLEARED,
  GAME_STATUS_PLAYING,
} from "../constants/gameOptions"
import type {
  ActivityItem,
  GameItem,
  GameStats,
  TrophyCategory,
} from "../types/models"

// 画面遷移・キャンセル戻り時のローディングちらつきを防ぐためのインメモリキャッシュ
// ユーザーIDごとにデータを隔離し、ログアウトやユーザー切替時は自動で破棄する

export interface CachedGamesList {
  games: GameItem[]
  stats: GameStats
}

export interface CachedActivitiesPage {
  activities: ActivityItem[]
  nextPage: number | null
}

let cachedUserId: number | null = null
let cachedGamesList: CachedGamesList | null = null
const cachedGamesById = new Map<number, GameItem>()
let cachedTrophyCategories: TrophyCategory[] | null = null
let cachedActivitiesPage: CachedActivitiesPage | null = null

// ゲーム配列からステータス別の件数とクリア率を再計算する
function calculateGameStats(games: GameItem[]): GameStats {
  let unplayedCount = 0
  let playingCount = 0
  let clearedCount = 0

  for (const game of games) {
    if (game.status === GAME_STATUS_BACKLOG) {
      unplayedCount += 1
    } else if (game.status === GAME_STATUS_PLAYING) {
      playingCount += 1
    } else if (game.status === GAME_STATUS_CLEARED) {
      clearedCount += 1
    }
  }

  const totalCount = games.length
  let clearRate = 0
  if (totalCount > 0) {
    clearRate = Math.floor((clearedCount * 100) / totalCount)
  }

  return {
    total_count: totalCount,
    unplayed_count: unplayedCount,
    playing_count: playingCount,
    cleared_count: clearedCount,
    clear_rate: clearRate,
  }
}

// 保持しているすべての画面キャッシュを初期化する（ログアウト時など）
export function clearPageCache(): void {
  cachedUserId = null
  cachedGamesList = null
  cachedGamesById.clear()
  cachedTrophyCategories = null
  cachedActivitiesPage = null
}

// ログイン中ユーザーの変更を検知し、別ユーザーに切り替わった場合はキャッシュを破棄する
export function syncPageCacheUser(userId: number | null): void {
  if (userId === null) {
    clearPageCache()
    return
  }

  if (cachedUserId !== null && cachedUserId !== userId) {
    clearPageCache()
  }

  cachedUserId = userId
}

export function getCachedGamesList(): CachedGamesList | null {
  return cachedGamesList
}

// ゲーム一覧と統計をキャッシュし、各ゲームの詳細マップにも反映する
export function setCachedGamesList(games: GameItem[], stats: GameStats): void {
  cachedGamesList = { games, stats }
  cachedGamesById.clear()
  for (const game of games) {
    cachedGamesById.set(game.id, game)
  }
}

export function getCachedGame(gameId: number): GameItem | null {
  const found = cachedGamesById.get(gameId)
  if (!found) {
    return null
  }
  return found
}

// ゲームの新規作成・更新時に詳細キャッシュと一覧キャッシュを即時反映する
export function upsertCachedGame(game: GameItem): void {
  cachedGamesById.set(game.id, game)

  if (!cachedGamesList) {
    return
  }

  const exists = cachedGamesList.games.some((item) => item.id === game.id)
  let nextGames: GameItem[]
  if (exists) {
    nextGames = cachedGamesList.games.map((item) => {
      if (item.id === game.id) {
        return game
      }
      return item
    })
  } else {
    nextGames = [game, ...cachedGamesList.games]
  }

  cachedGamesList = {
    games: nextGames,
    stats: calculateGameStats(nextGames),
  }
}

// ゲーム削除時に詳細キャッシュと一覧キャッシュから即時除去する
export function removeCachedGame(gameId: number): void {
  cachedGamesById.delete(gameId)

  if (!cachedGamesList) {
    return
  }

  const nextGames = cachedGamesList.games.filter((item) => item.id !== gameId)
  cachedGamesList = {
    games: nextGames,
    stats: calculateGameStats(nextGames),
  }
}

export function getCachedTrophyCategories(): TrophyCategory[] | null {
  return cachedTrophyCategories
}

export function setCachedTrophyCategories(categories: TrophyCategory[]): void {
  cachedTrophyCategories = categories
}

export function getCachedActivitiesPage(): CachedActivitiesPage | null {
  return cachedActivitiesPage
}

export function setCachedActivitiesPage(
  activities: ActivityItem[],
  nextPage: number | null,
): void {
  cachedActivitiesPage = { activities, nextPage }
}
