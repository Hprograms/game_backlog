// APIから受け取ったISO日付・日時文字列を画面表示用へ変換するユーティリティ

// 「YYYY-MM-DD」またはISO日時を「YYYY.MM.DD」へ変換する（未設定なら「未記録」）
export function formatDotDate(
  isoDate: string | null | undefined,
  fallbackText = "未記録"
): string {
  if (!isoDate) {
    return fallbackText
  }

  const datePart = isoDate.slice(0, 10)
  const parts = datePart.split("-")
  if (parts.length !== 3) {
    return isoDate
  }

  return `${parts[0]}.${parts[1]}.${parts[2]}`
}

// ISO日時文字列を冒険の書向けの「YYYY年MM月DD日 HH:MM」へ変換する
export function formatJapaneseDateTime(isoDateTime: string): string {
  const date = new Date(isoDateTime)
  if (Number.isNaN(date.getTime())) {
    return isoDateTime
  }

  const year = date.getFullYear()
  const month = String(date.getMonth() + 1).padStart(2, "0")
  const day = String(date.getDate()).padStart(2, "0")
  const hours = String(date.getHours()).padStart(2, "0")
  const minutes = String(date.getMinutes()).padStart(2, "0")

  return `${year}年${month}月${day}日 ${hours}:${minutes}`
}
