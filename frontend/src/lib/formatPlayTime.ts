// プレイ時間（分）およびタイマー経過時間（秒）を読みやすい文字列へ変換するユーティリティ

const MINUTES_PER_HOUR = 60
const SECONDS_PER_HOUR = 3600
const SECONDS_PER_MINUTE = 60

// 分単位のプレイ時間を「○時間○分」または「○分」に変換する
export function formatPlayTime(minutes: number | null | undefined): string {
  if (minutes === null || minutes === undefined) {
    return "未記録"
  }

  const hours = Math.floor(minutes / MINUTES_PER_HOUR)
  const remainingMinutes = minutes % MINUTES_PER_HOUR

  if (hours > 0) {
    return `${hours}時間${remainingMinutes}分`
  }

  return `${remainingMinutes}分`
}

// 秒単位の経過時間をタイマー表示用の「HH:MM:SS」形式へ変換する
export function formatElapsedTimer(totalSeconds: number): string {
  const safeSeconds = Math.max(0, Math.floor(totalSeconds))
  const hours = Math.floor(safeSeconds / SECONDS_PER_HOUR)
  const minutes = Math.floor((safeSeconds % SECONDS_PER_HOUR) / SECONDS_PER_MINUTE)
  const seconds = safeSeconds % SECONDS_PER_MINUTE

  const paddedHours = String(hours).padStart(2, "0")
  const paddedMinutes = String(minutes).padStart(2, "0")
  const paddedSeconds = String(seconds).padStart(2, "0")

  return `${paddedHours}:${paddedMinutes}:${paddedSeconds}`
}
