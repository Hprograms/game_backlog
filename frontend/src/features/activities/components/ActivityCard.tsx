import { formatJapaneseDateTime } from "../../../lib/formatDate"
import type { ActivityActionType, ActivityItem } from "../../../types/models"

// 冒険の書の履歴1行をRPGメッセージウィンドウ風に表示するコンポーネント

interface ActivityCardProps {
  activity: ActivityItem
  heroName: string
}

interface ActivityTheme {
  icon: string
  borderClass: string
  iconColorClass: string
}

// アクション種別ごとのアイコンと配色スタイルを返す
function getActivityTheme(actionType: ActivityActionType): ActivityTheme {
  if (actionType === "started") {
    return {
      icon: "sports_esports",
      borderClass: "border-blue-400/65",
      iconColorClass: "text-blue-400",
    }
  }

  if (actionType === "cleared") {
    return {
      icon: "emoji_events",
      borderClass: "border-yellow-400/65",
      iconColorClass: "text-yellow-400",
    }
  }

  if (actionType === "reviewed") {
    return {
      icon: "rate_review",
      borderClass: "border-green-400/65",
      iconColorClass: "text-green-400",
    }
  }

  if (actionType === "level_up") {
    return {
      icon: "trending_up",
      borderClass: "border-purple-400/65",
      iconColorClass: "text-purple-400",
    }
  }

  return {
    icon: "military_tech",
    borderClass: "border-orange-400/65",
    iconColorClass: "text-orange-400",
  }
}

// RPG風のログ文章を組み立てる
function buildActivityMessage(activity: ActivityItem, heroName: string): string {
  if (activity.action_type === "started") {
    return `＊ 勇者 ${heroName} は 『${activity.game_title}』 の ぼうけんを はじめた！`
  }

  if (activity.action_type === "cleared") {
    return `＊ 勇者 ${heroName} は 『${activity.game_title}』 を クリアした！`
  }

  if (activity.action_type === "reviewed") {
    return `＊ 勇者 ${heroName} は 『${activity.game_title}』 の レビューを かいた！`
  }

  if (activity.action_type === "level_up") {
    return `＊ 勇者 ${heroName} は レベルが あがった！`
  }

  return `＊ 勇者 ${heroName} は トロフィーを てにいれた！`
}

export function ActivityCard({ activity, heroName }: ActivityCardProps) {
  const theme = getActivityTheme(activity.action_type)
  const messageText = buildActivityMessage(activity, heroName)

  return (
    <article
      className={`flex min-h-[5.5rem] items-start gap-3.5 rounded-xl border bg-slate-950/80 px-5 py-4 shadow-lg sm:items-center ${theme.borderClass}`}
    >
      <span
        aria-hidden="true"
        className={`material-symbols-outlined shrink-0 text-3xl ${theme.iconColorClass}`}
      >
        {theme.icon}
      </span>

      <div className="flex min-w-0 flex-1 flex-col items-start justify-between gap-2 sm:flex-row sm:items-end sm:gap-4">
        <p className="font-dot text-sm leading-relaxed text-slate-50 sm:text-base">
          {messageText}
        </p>
        <time
          dateTime={activity.occurred_at}
          className="shrink-0 self-end text-xs whitespace-nowrap text-slate-400 sm:self-auto"
        >
          {formatJapaneseDateTime(activity.occurred_at)}
        </time>
      </div>
    </article>
  )
}
