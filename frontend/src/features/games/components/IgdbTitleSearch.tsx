import { useEffect, useRef, useState, type KeyboardEvent } from "react"
import { useAuth } from "@clerk/clerk-react"
import { searchIgdbGames } from "../api/gamesApi"
import type { IgdbSearchResult } from "../types/gameForm"

// ゲームタイトル入力欄とIGDBサジェスト候補リスト（デバウンス検索・キーボード選択対応）

const MIN_QUERY_LENGTH = 2
const SEARCH_DEBOUNCE_MS = 300

interface IgdbTitleSearchProps {
  value: string
  readOnly: boolean
  onChange: (nextTitle: string) => void
  onSelectSuggestion: (suggestion: IgdbSearchResult) => void
}

// 矢印キー（上下）の押下に応じて次に選択する候補インデックスを計算する
function calculateNextSuggestionIndex(
  currentIndex: number,
  key: "ArrowDown" | "ArrowUp",
  totalItems: number
): number {
  if (key === "ArrowDown") {
    if (currentIndex < 0) {
      return 0
    }
    return (currentIndex + 1) % totalItems
  }

  if (currentIndex <= 0) {
    return totalItems - 1
  }
  return currentIndex - 1
}

export function IgdbTitleSearch({
  value,
  readOnly,
  onChange,
  onSelectSuggestion,
}: IgdbTitleSearchProps) {
  const { getToken } = useAuth()
  const [suggestions, setSuggestions] = useState<IgdbSearchResult[]>([])
  const [selectedIndex, setSelectedIndex] = useState<number>(-1)
  const [isOpen, setIsOpen] = useState<boolean>(false)

  const debounceTimerRef = useRef<number | null>(null)
  const abortControllerRef = useRef<AbortController | null>(null)
  const optionRefs = useRef<Array<HTMLButtonElement | null>>([])

  // アンマウント時にタイマーと進行中の通信を確実に中断する
  useEffect(() => {
    return () => {
      if (debounceTimerRef.current !== null) {
        window.clearTimeout(debounceTimerRef.current)
      }
      if (abortControllerRef.current) {
        abortControllerRef.current.abort()
      }
    }
  }, [])

  function closeSuggestions() {
    setIsOpen(false)
    setSuggestions([])
    setSelectedIndex(-1)
  }

  function handleInputChange(nextValue: string) {
    onChange(nextValue)

    if (readOnly) {
      return
    }

    if (debounceTimerRef.current !== null) {
      window.clearTimeout(debounceTimerRef.current)
    }

    const trimmedQuery = nextValue.trim()
    if (trimmedQuery.length < MIN_QUERY_LENGTH) {
      closeSuggestions()
      return
    }

    debounceTimerRef.current = window.setTimeout(() => {
      void fetchSuggestions(trimmedQuery)
    }, SEARCH_DEBOUNCE_MS)
  }

  async function fetchSuggestions(query: string) {
    if (abortControllerRef.current) {
      abortControllerRef.current.abort()
    }
    const controller = new AbortController()
    abortControllerRef.current = controller

    try {
      const results = await searchIgdbGames(query, getToken, controller.signal)
      setSuggestions(results)
      setSelectedIndex(-1)
      setIsOpen(results.length > 0)
    } catch (caughtError) {
      if (caughtError instanceof DOMException && caughtError.name === "AbortError") {
        return
      }
      closeSuggestions()
    }
  }

  function handleChooseSuggestion(suggestion: IgdbSearchResult) {
    onSelectSuggestion(suggestion)
    closeSuggestions()
  }

  function handleKeyDown(event: KeyboardEvent<HTMLInputElement>) {
    // タイトル欄でEnterキーを押してもフォームが誤送信されないようにする
    if (event.key === "Enter") {
      event.preventDefault()
      if (isOpen && selectedIndex >= 0 && selectedIndex < suggestions.length) {
        handleChooseSuggestion(suggestions[selectedIndex])
      }
      return
    }

    if (!isOpen || suggestions.length === 0) {
      return
    }

    if (event.key === "Escape") {
      closeSuggestions()
      return
    }

    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault()
      const nextIndex = calculateNextSuggestionIndex(
        selectedIndex,
        event.key,
        suggestions.length
      )
      setSelectedIndex(nextIndex)

      const targetElement = optionRefs.current[nextIndex]
      if (targetElement) {
        targetElement.scrollIntoView({ block: "nearest" })
      }
    }
  }

  return (
    <div className="relative">
      <label
        htmlFor="game-title-input"
        className="mb-1.5 block text-xs font-semibold text-slate-400"
      >
        タイトル
      </label>

      <input
        id="game-title-input"
        type="text"
        required
        readOnly={readOnly}
        autoComplete="off"
        value={value}
        placeholder="ゲームタイトルを検索"
        onChange={(event) => handleInputChange(event.target.value)}
        onKeyDown={handleKeyDown}
        className="w-full border-b border-white/20 bg-transparent pb-2 text-xl font-bold text-slate-50 placeholder-slate-400/50 outline-none transition focus:border-cyan-400 sm:text-2xl"
      />

      {isOpen && suggestions.length > 0 && (
        <div
          role="listbox"
          className="absolute right-0 left-0 top-[calc(100%+0.35rem)] z-30 max-h-[280px] overflow-y-auto rounded-lg border border-slate-400/30 bg-slate-950/95 shadow-2xl"
        >
          {suggestions.map((suggestion, index) => {
            const isSelected = index === selectedIndex
            let itemBgClass = "bg-transparent hover:bg-cyan-400/10"
            if (isSelected) {
              itemBgClass = "bg-cyan-400/15"
            }

            let thumbnailElement = (
              <span className="material-symbols-outlined flex h-11 w-14 shrink-0 items-center justify-center rounded bg-white/5 text-slate-500">
                sports_esports
              </span>
            )
            if (suggestion.image) {
              thumbnailElement = (
                <img
                  src={suggestion.image}
                  alt=""
                  loading="lazy"
                  className="h-11 w-14 shrink-0 rounded object-cover"
                />
              )
            }

            return (
              <button
                key={`${suggestion.name}-${index}`}
                ref={(element) => {
                  optionRefs.current[index] = element
                }}
                type="button"
                role="option"
                aria-selected={isSelected}
                onClick={() => handleChooseSuggestion(suggestion)}
                className={`flex min-h-[62px] w-full items-center gap-3 border-b border-white/5 px-3 py-2 text-left text-slate-50 transition last:border-b-0 ${itemBgClass}`}
              >
                {thumbnailElement}
                <span className="truncate text-sm font-semibold">
                  {suggestion.name}
                </span>
              </button>
            )
          })}
        </div>
      )}
    </div>
  )
}
