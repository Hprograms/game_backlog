import type { GameStats } from "../../../types/models"

// ゲーム一覧上部に表示するHUD風の統計サマリーパネル（全数・未着手・プレイ中・クリア率）

interface GameStatsPanelProps {
  stats: GameStats
}

export function GameStatsPanel({ stats }: GameStatsPanelProps) {
  return (
    <section
      aria-label="ゲーム進行サマリー"
      className="mb-5 rounded-xl border border-white/10 bg-slate-800/85 p-4 shadow-xl backdrop-blur"
    >
      <div className="grid grid-cols-2 gap-y-4 text-center md:grid-cols-4">
        <div className="border-r border-white/10 px-2">
          <div className="mb-1.5 text-blue-400">
            <span className="material-symbols-outlined text-2xl drop-shadow-[0_0_8px_currentColor]">
              sports_esports
            </span>
          </div>
          <div className="text-2xl font-extrabold text-white">{stats.total_count}</div>
          <div className="mt-1 text-xs tracking-wider text-slate-400">全ゲーム</div>
        </div>

        <div className="px-2 md:border-r md:border-white/10">
          <div className="mb-1.5 text-slate-400">
            <span className="material-symbols-outlined text-2xl drop-shadow-[0_0_8px_currentColor]">
              layers
            </span>
          </div>
          <div className="text-2xl font-extrabold text-white">{stats.unplayed_count}</div>
          <div className="mt-1 text-xs tracking-wider text-slate-400">未着手</div>
        </div>

        <div className="border-r border-white/10 px-2">
          <div className="mb-1.5 text-cyan-400">
            <span className="material-symbols-outlined text-2xl drop-shadow-[0_0_8px_currentColor]">
              play_circle
            </span>
          </div>
          <div className="text-2xl font-extrabold text-white">{stats.playing_count}</div>
          <div className="mt-1 text-xs tracking-wider text-slate-400">プレイ中</div>
        </div>

        <div className="px-2">
          <div className="mb-1.5 text-emerald-400">
            <span className="material-symbols-outlined text-2xl drop-shadow-[0_0_8px_currentColor]">
              emoji_events
            </span>
          </div>
          <div className="text-2xl font-extrabold text-white">{stats.cleared_count}</div>
          <div className="mt-1 mb-2 text-xs tracking-wider text-slate-400">
            クリア済 ({stats.clear_rate}%)
          </div>
          <div className="mx-auto h-1 w-3/5 overflow-hidden rounded-full bg-white/10">
            <div
              className="h-full rounded-full bg-cyan-400 shadow-[0_0_10px_#00e5ff] transition-all duration-300"
              style={{ width: `${stats.clear_rate}%` }}
            />
          </div>
        </div>
      </div>
    </section>
  )
}
