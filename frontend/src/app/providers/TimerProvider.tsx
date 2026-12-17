import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useRef,
  useState,
  type ReactNode,
} from "react"
import { useAuth } from "@clerk/clerk-react"
import { recordTimerSession } from "../../features/timer/api/recordTimerSession"
import { FloatingTimerBar } from "../../features/timer/components/FloatingTimerBar"
import { TimerPauseModal } from "../../features/timer/components/TimerPauseModal"
import { upsertCachedGame } from "../../lib/pageCache"
import { useCurrentUser } from "./CurrentUserProvider"
import { useRewardModals } from "./RewardModalProvider"

// ページを移動しても計測が途切れないよう、アプリ全体でプレイタイマー状態を管理するProvider

interface ActiveTimerTarget {
  gameId: number
  gameTitle: string
  gameImageUrl: string | null
}

interface TimerContextValue {
  activeGameId: number | null
  lastSavedRevision: number
  startTimer: (target: ActiveTimerTarget) => void
}

const TimerContext = createContext<TimerContextValue | null>(null)

const WARNING_AUTO_HIDE_MS = 3000

export function TimerProvider({ children }: { children: ReactNode }) {
  const { getToken } = useAuth()
  const { setUser } = useCurrentUser()
  const { showRewards } = useRewardModals()

  const [target, setTarget] = useState<ActiveTimerTarget | null>(null)
  const [isRunning, setIsRunning] = useState<boolean>(false)
  const [isPausedModalOpen, setIsPausedModalOpen] = useState<boolean>(false)
  const [elapsedSeconds, setElapsedSeconds] = useState<number>(0)
  const [warningMessage, setWarningMessage] = useState<string | null>(null)
  const [errorMessage, setErrorMessage] = useState<string | null>(null)
  const [isSubmitting, setIsSubmitting] = useState<boolean>(false)
  // タイマー保存後にゲーム一覧画面が自動再読み込みできるようバージョン番号を増やす
  const [lastSavedRevision, setLastSavedRevision] = useState<number>(0)

  const startedAtMsRef = useRef<number | null>(null)
  const warningTimerRef = useRef<number | null>(null)

  // 計測中（isRunning === true）のあいだ1秒ごとに経過秒数を更新する
  useEffect(() => {
    if (!isRunning || startedAtMsRef.current === null) {
      return
    }

    const intervalId = window.setInterval(() => {
      if (startedAtMsRef.current !== null) {
        const nextSeconds = Math.floor((Date.now() - startedAtMsRef.current) / 1000)
        setElapsedSeconds(nextSeconds)
      }
    }, 1000)

    return () => {
      window.clearInterval(intervalId)
    }
  }, [isRunning])

  // アンマウント時に警告タイマーを片付ける
  useEffect(() => {
    return () => {
      if (warningTimerRef.current !== null) {
        window.clearTimeout(warningTimerRef.current)
      }
    }
  }, [])

  // タイマーを完全にリセットする共通処理
  function resetTimerState() {
    startedAtMsRef.current = null
    setTarget(null)
    setIsRunning(false)
    setIsPausedModalOpen(false)
    setElapsedSeconds(0)
    setErrorMessage(null)
    setWarningMessage(null)
  }

  // 新しいゲームのプレイ計測を開始する（別ゲームを計測中なら警告を出してブロックする）
  const startTimer = useCallback(
    (nextTarget: ActiveTimerTarget) => {
      if (target !== null) {
        setWarningMessage("他のゲームを記録中です。")
        if (warningTimerRef.current !== null) {
          window.clearTimeout(warningTimerRef.current)
        }
        warningTimerRef.current = window.setTimeout(() => {
          setWarningMessage(null)
        }, WARNING_AUTO_HIDE_MS)
        return
      }

      startedAtMsRef.current = Date.now()
      setTarget(nextTarget)
      setElapsedSeconds(0)
      setErrorMessage(null)
      setWarningMessage(null)
      setIsPausedModalOpen(false)
      setIsRunning(true)
    },
    [target]
  )

  // 計測を一時停止して確認モーダルを開く
  function handlePause() {
    if (startedAtMsRef.current !== null) {
      const latestSeconds = Math.floor((Date.now() - startedAtMsRef.current) / 1000)
      setElapsedSeconds(latestSeconds)
    }
    setIsRunning(false)
    setIsPausedModalOpen(true)
  }

  // 一時停止中のタイマーを再開する
  function handleResume() {
    startedAtMsRef.current = Date.now() - elapsedSeconds * 1000
    setErrorMessage(null)
    setIsPausedModalOpen(false)
    setIsRunning(true)
  }

  // 計測中の記録を破棄して閉じる
  function handleCancel() {
    const confirmed = window.confirm(
      "これまでの計測時間が失われます。本当に破棄しますか？"
    )
    if (!confirmed) {
      return
    }
    resetTimerState()
  }

  // 計測結果をRails APIへ保存し、経験値・トロフィーモーダルを表示する
  async function handleSave(isCleared: boolean) {
    if (!target || isSubmitting) {
      return
    }

    setIsSubmitting(true)
    setErrorMessage(null)

    try {
      const playTimeMinutes = Math.floor(elapsedSeconds / 60)
      const response = await recordTimerSession({
        gameId: target.gameId,
        playTimeMinutes: playTimeMinutes,
        isCleared: isCleared,
        getToken: getToken,
      })

      setUser(response.user)
      upsertCachedGame(response.game)
      setLastSavedRevision((previous) => previous + 1)
      resetTimerState()

      showRewards({
        expResult: response.exp_result,
        unlockedTrophies: response.unlocked_trophies,
      })
    } catch (caughtError) {
      if (caughtError instanceof Error) {
        setErrorMessage(caughtError.message)
      } else {
        setErrorMessage("プレイ記録を保存できませんでした。")
      }
    } finally {
      setIsSubmitting(false)
    }
  }

  let activeGameId: number | null = null
  if (target) {
    activeGameId = target.gameId
  }

  return (
    <TimerContext.Provider value={{ activeGameId, lastSavedRevision, startTimer }}>
      {children}

      {target && isRunning && (
        <FloatingTimerBar
          gameTitle={target.gameTitle}
          elapsedSeconds={elapsedSeconds}
          warningMessage={warningMessage}
          onPause={handlePause}
        />
      )}

      {target && isPausedModalOpen && (
        <TimerPauseModal
          gameTitle={target.gameTitle}
          gameImageUrl={target.gameImageUrl}
          elapsedSeconds={elapsedSeconds}
          isSubmitting={isSubmitting}
          errorMessage={errorMessage}
          onSave={(isCleared) => void handleSave(isCleared)}
          onResume={handleResume}
          onCancel={handleCancel}
        />
      )}
    </TimerContext.Provider>
  )
}

export function useTimer(): TimerContextValue {
  const context = useContext(TimerContext)
  if (!context) {
    throw new Error("useTimer must be used within TimerProvider")
  }
  return context
}
