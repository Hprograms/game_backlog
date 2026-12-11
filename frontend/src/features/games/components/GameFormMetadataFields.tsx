import { GAME_GENRES, GAME_PLATFORMS } from "../../../constants/gameOptions"
import type { GameFormValues } from "../types/gameForm"

// ゲーム登録・編集フォーム内の「プラットフォーム・ジャンル・購入日・プレイ時間・プレイ期間」入力群

interface GameFormMetadataFieldsProps {
  values: GameFormValues
  onChangeField: <K extends keyof GameFormValues>(
    field: K,
    value: GameFormValues[K]
  ) => void
}

export function GameFormMetadataFields({
  values,
  onChangeField,
}: GameFormMetadataFieldsProps) {
  return (
    <>
      {/* プラットフォーム・ジャンル */}
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
        <div>
          <label className="mb-1.5 block text-xs font-semibold text-slate-400">
            プラットフォーム
          </label>
          <select
            value={values.platform}
            onChange={(event) => onChangeField("platform", event.target.value)}
            className="w-full border-b border-white/20 bg-transparent py-2 text-sm text-slate-50 outline-none focus:border-cyan-400"
          >
            <option value="" className="bg-slate-900">
              選択してください
            </option>
            {GAME_PLATFORMS.map((platform) => (
              <option key={platform} value={platform} className="bg-slate-900">
                {platform}
              </option>
            ))}
          </select>
        </div>

        <div>
          <label className="mb-1.5 block text-xs font-semibold text-slate-400">
            ジャンル
          </label>
          <select
            value={values.genre}
            onChange={(event) => onChangeField("genre", event.target.value)}
            className="w-full border-b border-white/20 bg-transparent py-2 text-sm text-slate-50 outline-none focus:border-cyan-400"
          >
            <option value="" className="bg-slate-900">
              選択してください
            </option>
            {GAME_GENRES.map((genre) => (
              <option key={genre} value={genre} className="bg-slate-900">
                {genre}
              </option>
            ))}
          </select>
        </div>
      </div>

      {/* 購入日・プレイ時間 */}
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
        <div>
          <label className="mb-1.5 block text-xs font-semibold text-slate-400">
            購入日
          </label>
          <input
            type="date"
            value={values.purchased_at}
            onChange={(event) => onChangeField("purchased_at", event.target.value)}
            className="w-full border-b border-white/20 bg-transparent py-2 text-sm text-slate-50 outline-none focus:border-cyan-400"
          />
        </div>

        <div>
          <label className="mb-1.5 block text-xs font-semibold text-slate-400">
            プレイ時間
          </label>
          <div className="flex items-end gap-3">
            <div className="flex flex-1 items-end gap-1.5">
              <input
                type="number"
                min={0}
                step={1}
                placeholder="0"
                aria-label="プレイ時間（時間）"
                value={values.play_time_hours}
                onChange={(event) =>
                  onChangeField("play_time_hours", event.target.value)
                }
                className="w-full border-b border-white/20 bg-transparent py-1.5 text-sm text-slate-50 outline-none focus:border-cyan-400"
              />
              <span className="pb-1 text-xs whitespace-nowrap text-slate-400">
                時間
              </span>
            </div>

            <div className="flex flex-1 items-end gap-1.5">
              <input
                type="number"
                min={0}
                step={1}
                placeholder="0"
                aria-label="プレイ時間（分）"
                value={values.play_time_minutes}
                onChange={(event) =>
                  onChangeField("play_time_minutes", event.target.value)
                }
                className="w-full border-b border-white/20 bg-transparent py-1.5 text-sm text-slate-50 outline-none focus:border-cyan-400"
              />
              <span className="pb-1 text-xs whitespace-nowrap text-slate-400">分</span>
            </div>
          </div>
        </div>
      </div>

      {/* プレイ期間 */}
      <div>
        <label className="mb-1.5 block text-xs font-semibold text-slate-400">
          プレイ期間
        </label>
        <div className="flex items-center gap-2">
          <input
            type="date"
            value={values.started_at}
            onChange={(event) => onChangeField("started_at", event.target.value)}
            className="w-full border-b border-white/20 bg-transparent py-1.5 text-sm text-slate-50 outline-none focus:border-cyan-400"
          />
          <span className="font-bold text-slate-400">〜</span>
          <input
            type="date"
            value={values.finished_at}
            onChange={(event) => onChangeField("finished_at", event.target.value)}
            className="w-full border-b border-white/20 bg-transparent py-1.5 text-sm text-slate-50 outline-none focus:border-cyan-400"
          />
        </div>
      </div>
    </>
  )
}
