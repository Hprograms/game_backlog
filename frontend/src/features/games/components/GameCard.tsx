import { Link } from "react-router-dom"
import {
  GAME_STATUS_CLEARED,
  GAME_STATUS_PLAYING,
  type GameStatus,
} from "../../../constants/gameOptions"
import type { GameItem } from "../../../types/models"

// ゲーム棚に並べるポスター形式のカードコンポーネント
// ホバーで「タイマー開始・編集・削除」ボタンと詳細情報を表示する

interface GameCardProps {
  game: GameItem
  isTimerActive: boolean
  onStartTimer: (game: GameItem) => void
  onDelete: (game: GameItem) => void
}

// ステータスごとのドット発光カラークラスを返す
function getStatusDotClass(status: GameStatus): string {
  if (status === GAME_STATUS_PLAYING) {
    return "bg-cyan-400 shadow-[0_0_8px_#00e5ff]"
  }

  if (status === GAME_STATUS_CLEARED) {
    return "bg-emerald-500 shadow-[0_0_8px_#10b981]"
  }

  return "bg-slate-400"
}

export function GameCard({
  game,
  isTimerActive,
  onStartTimer,
  onDelete,
}: GameCardProps) {
  let activeBorderClass = "border-white/10"
  if (isTimerActive) {
    activeBorderClass =
      "border-cyan-400 -translate-y-1 shadow-[0_0_20px_rgba(0,229,255,0.5)]"
  }

  let ratingLabel = "未評価"
  if (game.rating !== null) {
    ratingLabel = `${game.rating}.0`
  }

  let posterElement = (
    <div className="flex h-full w-full flex-col items-center justify-center bg-slate-800 text-slate-500">
      <span className="material-symbols-outlined mb-2 text-5xl opacity-50">image</span>
      <span className="text-xs">No Image</span>
    </div>
  )
  if (game.image_url) {
    posterElement = (
      <img
        src={game.image_url}
        alt={`${game.title}のパッケージ画像`}
        className="h-full w-full object-cover transition duration-500 group-hover:scale-105"
      />
    )
  }

  return (
    <article
      className={`group relative aspect-[3/4] overflow-hidden rounded-xl border bg-slate-800/80 transition duration-300 hover:z-10 hover:-translate-y-2 hover:scale-[1.02] hover:border-cyan-400 hover:shadow-[0_10px_30px_rgba(0,229,255,0.3),0_0_15px_rgba(124,58,237,0.3)] ${activeBorderClass}`}
    >
      {/* 右上のクイック操作ボタン（ホバーで出現） */}
      <div className="absolute top-3 right-3 z-20 flex -translate-y-2 gap-1.5 opacity-0 transition duration-300 group-hover:translate-y-0 group-hover:opacity-100">
        <button
          type="button"
          title="プレイ開始"
          onClick={() => onStartTimer(game)}
          className="flex h-8 w-8 items-center justify-center rounded-full border border-white/20 bg-slate-900/75 text-white backdrop-blur transition hover:scale-110 hover:border-emerald-500 hover:bg-emerald-500 hover:text-slate-950"
        >
          <span className="material-symbols-outlined text-lg">play_arrow</span>
        </button>

        <Link
          to={`/games/${game.id}/edit`}
          title="編集"
          className="flex h-8 w-8 items-center justify-center rounded-full border border-white/20 bg-slate-900/75 text-white backdrop-blur transition hover:scale-110 hover:border-cyan-400 hover:bg-cyan-400 hover:text-slate-950"
        >
          <span className="material-symbols-outlined text-lg">edit</span>
        </Link>

        <button
          type="button"
          title="削除"
          onClick={() => onDelete(game)}
          className="flex h-8 w-8 items-center justify-center rounded-full border border-white/20 bg-slate-900/75 text-white backdrop-blur transition hover:scale-110 hover:border-red-500 hover:bg-red-500"
        >
          <span className="material-symbols-outlined text-lg">delete</span>
        </button>
      </div>

      {/* カード全体リンク（詳細画面へ遷移） */}
      <Link to={`/games/${game.id}`} className="block h-full w-full">
        {posterElement}

        <div className="absolute inset-0 flex flex-col justify-end bg-gradient-to-t from-black/95 via-black/45 to-transparent p-3 transition duration-300 group-hover:via-black/75">
          <h3 className="mb-1 line-clamp-2 text-sm font-bold leading-snug text-white drop-shadow">
            {game.title}
          </h3>

          <div className="flex items-center gap-1.5 text-xs text-slate-300">
            <span className={`h-2 w-2 rounded-full ${getStatusDotClass(game.status)}`} />
            <span>{game.status}</span>
          </div>

          {/* ホバー時に展開されるプラットフォーム＆星評価 */}
          <div className="max-h-0 overflow-hidden opacity-0 transition-all duration-300 group-hover:mt-2.5 group-hover:max-h-24 group-hover:opacity-100">
            <div className="flex flex-col gap-1 text-xs text-slate-400">
              <div className="flex items-center gap-1.5">
                <span className="material-symbols-outlined text-base">desktop_windows</span>
                <span>{game.platform || "未設定"}</span>
              </div>
              <div className="flex items-center gap-1.5">
                <span className="material-symbols-outlined text-base text-amber-400">
                  star
                </span>
                <span>{ratingLabel}</span>
              </div>
            </div>
          </div>
        </div>
      </Link>
    </article>
  )
}
