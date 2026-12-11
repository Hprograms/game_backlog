import { useState, type FormEvent } from "react"
import { Link } from "react-router-dom"
import {
  GAME_GENRES,
  GAME_PLATFORMS,
  GAME_STATUSES,
  GAME_STATUS_BACKLOG,
  GAME_STATUS_CLEARED,
  GAME_STATUS_PLAYING,
  type GameStatus,
} from "../../../constants/gameOptions"
import type { GameFormValues, IgdbSearchResult } from "../types/gameForm"
import { GameFormMetadataFields } from "./GameFormMetadataFields"
import { IgdbTitleSearch } from "./IgdbTitleSearch"
import { PosterUploader } from "./PosterUploader"
import { StarRatingInput } from "./StarRatingInput"

// ゲーム新規登録・編集の両画面で共通利用するフォーム本体コンポーネント

interface GameFormProps {
  mode: "create" | "edit"
  initialValues: GameFormValues
  initialPreviewUrl: string | null
  cancelTo: string
  isSubmitting: boolean
  errors: string[]
  onSubmit: (values: GameFormValues) => Promise<void>
}

// IGDB候補の配列からアプリ対応済みの選択肢に一致する最初の値を探す
function findMatchingOption(
  candidates: string[],
  allowedOptions: readonly string[]
): string | null {
  for (const option of allowedOptions) {
    if (candidates.includes(option)) {
      return option
    }
  }
  return null
}

// 選択中ステータスのタブ配色クラスを返す
function getStatusTabClass(status: GameStatus, isSelected: boolean): string {
  if (!isSelected) {
    return "text-slate-400 hover:text-slate-200"
  }

  if (status === GAME_STATUS_PLAYING) {
    return "bg-cyan-400/15 text-cyan-400"
  }

  if (status === GAME_STATUS_CLEARED) {
    return "bg-emerald-500/15 text-emerald-400"
  }

  return "bg-white/10 text-slate-50"
}

export function GameForm({
  mode,
  initialValues,
  initialPreviewUrl,
  cancelTo,
  isSubmitting,
  errors,
  onSubmit,
}: GameFormProps) {
  const [values, setValues] = useState<GameFormValues>(initialValues)
  const [previewUrl, setPreviewUrl] = useState<string | null>(initialPreviewUrl)

  const isEditMode = mode === "edit"

  let headingIcon = "add_circle"
  let headingText = "新しいゲームを登録"
  if (isEditMode) {
    headingIcon = "settings_suggest"
    headingText = "ステータス設定"
  }

  let submitButtonLabel = "保存する"
  if (isSubmitting) {
    submitButtonLabel = "保存中..."
  }

  function updateField<K extends keyof GameFormValues>(
    field: K,
    value: GameFormValues[K]
  ) {
    setValues((previous) => ({ ...previous, [field]: value }))
  }

  function handleSelectSuggestion(suggestion: IgdbSearchResult) {
    const matchedPlatform = findMatchingOption(suggestion.platforms, GAME_PLATFORMS)
    const matchedGenre = findMatchingOption(suggestion.genres, GAME_GENRES)

    setValues((previous) => {
      let nextPlatform = previous.platform
      if (matchedPlatform) {
        nextPlatform = matchedPlatform
      }

      let nextGenre = previous.genre
      if (matchedGenre) {
        nextGenre = matchedGenre
      }

      let nextIgdbRating = ""
      if (suggestion.igdb_rating !== null) {
        nextIgdbRating = String(suggestion.igdb_rating)
      }

      return {
        ...previous,
        title: suggestion.name,
        platform: nextPlatform,
        genre: nextGenre,
        igdb_rating: nextIgdbRating,
        developer: suggestion.developer || "",
        description: suggestion.description || "",
        igdb_image_url: suggestion.image || "",
        image_file: null,
      }
    })

    if (suggestion.image) {
      setPreviewUrl(suggestion.image)
    }
  }

  async function handleFormSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    await onSubmit(values)
  }

  return (
    <form
      onSubmit={(event) => void handleFormSubmit(event)}
      className="mx-auto max-w-[850px] rounded-2xl border border-white/10 bg-slate-800/85 p-5 shadow-2xl backdrop-blur sm:p-8"
    >
      {errors.length > 0 && (
        <div className="mb-5 rounded-xl border border-red-500 bg-red-500/10 p-4 text-sm text-red-300">
          <strong>エラーが発生しました:</strong>
          <ul className="mt-2 list-disc pl-5">
            {errors.map((message, index) => (
              <li key={`${message}-${index}`}>{message}</li>
            ))}
          </ul>
        </div>
      )}

      <div className="mb-6 flex items-center gap-3 border-b border-white/10 pb-4">
        <span className="material-symbols-outlined text-3xl text-cyan-400">
          {headingIcon}
        </span>
        <h1 className="text-xl font-bold text-white">{headingText}</h1>
      </div>

      {/* 上段：ポスター画像と基本項目 */}
      <div className="grid grid-cols-1 gap-6 md:grid-cols-12">
        <div className="md:col-span-4">
          <PosterUploader
            previewUrl={previewUrl}
            onSelectFile={(file, localPreviewUrl) => {
              setValues((previous) => ({
                ...previous,
                image_file: file,
                igdb_image_url: "",
              }))
              setPreviewUrl(localPreviewUrl)
            }}
            onClear={() => {
              setValues((previous) => ({
                ...previous,
                image_file: null,
                igdb_image_url: "",
              }))
              setPreviewUrl(null)
            }}
          />
        </div>

        <div className="flex flex-col justify-between gap-4 md:col-span-8">
          <IgdbTitleSearch
            value={values.title}
            readOnly={isEditMode}
            onChange={(nextTitle) => updateField("title", nextTitle)}
            onSelectSuggestion={handleSelectSuggestion}
          />
          <GameFormMetadataFields values={values} onChangeField={updateField} />
        </div>
      </div>

      {/* 中段：ステータスと星評価 */}
      <div className="mt-8 grid grid-cols-1 gap-6 border-t border-dashed border-white/10 pt-6 sm:grid-cols-2">
        <div>
          <span className="mb-2 block text-xs font-semibold text-slate-400">
            ステータス <span className="text-cyan-400">*</span>
          </span>
          <div className="flex gap-1 rounded-lg bg-slate-900/60 p-1">
            {GAME_STATUSES.map((status) => {
              const isSelected = values.status === status
              return (
                <button
                  key={status}
                  type="button"
                  onClick={() => updateField("status", status)}
                  className={`flex-1 rounded-md py-2 text-xs font-semibold transition ${getStatusTabClass(status, isSelected)}`}
                >
                  {status}
                </button>
              )
            })}
          </div>
        </div>

        <div className="flex flex-col justify-center">
          <span className="mb-2 block text-xs font-semibold text-slate-400">評価</span>
          <StarRatingInput
            value={values.rating}
            onChange={(nextRating) => updateField("rating", nextRating)}
          />
        </div>
      </div>

      {/* 下段：メモ */}
      <div className="mt-6">
        <label
          htmlFor="game-memo-input"
          className="mb-1.5 block text-xs font-semibold text-slate-400"
        >
          メモ
        </label>
        <textarea
          id="game-memo-input"
          rows={3}
          placeholder="感想や攻略メモ"
          value={values.memo}
          onChange={(event) => updateField("memo", event.target.value)}
          className="w-full rounded-lg border border-white/10 bg-slate-900/40 p-3.5 text-sm text-slate-50 placeholder-slate-400/50 outline-none transition focus:border-cyan-400 focus:bg-slate-900/60"
        />
      </div>

      <div className="mt-6 flex items-center justify-end gap-4">
        <Link
          to={cancelTo}
          className="text-sm font-medium text-slate-400 transition hover:text-slate-100"
        >
          キャンセル
        </Link>

        <button
          type="submit"
          disabled={isSubmitting}
          className="rounded-lg bg-violet-600 px-8 py-2.5 text-sm font-semibold text-white shadow-[0_4px_15px_rgba(124,58,237,0.4)] transition hover:-translate-y-0.5 hover:bg-violet-700 disabled:opacity-60"
        >
          {submitButtonLabel}
        </button>
      </div>
    </form>
  )
}

// 新規作成フォームの初期値を生成するヘルパー関数
export function createEmptyGameFormValues(): GameFormValues {
  return {
    title: "",
    platform: "",
    genre: "",
    status: GAME_STATUS_BACKLOG,
    rating: null,
    purchased_at: "",
    play_time_hours: "",
    play_time_minutes: "",
    started_at: "",
    finished_at: "",
    memo: "",
    igdb_rating: "",
    developer: "",
    description: "",
    igdb_image_url: "",
    image_file: null,
  }
}
