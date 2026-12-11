import { createContext, useCallback, useContext, useState, type ReactNode } from "react"
import { ExpResultModal } from "../../features/rewards/components/ExpResultModal"
import { TrophyResultModal } from "../../features/rewards/components/TrophyResultModal"
import type { ExpResultData, UnlockedTrophy } from "../../types/models"

// 経験値リザルトモーダルとトロフィー獲得モーダルを全画面共通で制御するProvider
// 両方同時に発生した場合は「経験値モーダル → 閉じたらトロフィーモーダル」の順で自然に表示する

interface ShowRewardsParams {
  expResult?: ExpResultData | null
  unlockedTrophies?: UnlockedTrophy[]
}

interface RewardModalContextValue {
  showRewards: (params: ShowRewardsParams) => void
}

const RewardModalContext = createContext<RewardModalContextValue | null>(null)

export function RewardModalProvider({ children }: { children: ReactNode }) {
  const [expResult, setExpResult] = useState<ExpResultData | null>(null)
  const [unlockedTrophies, setUnlockedTrophies] = useState<UnlockedTrophy[]>([])

  const showRewards = useCallback((params: ShowRewardsParams) => {
    if (params.expResult) {
      setExpResult(params.expResult)
    }

    if (params.unlockedTrophies && params.unlockedTrophies.length > 0) {
      setUnlockedTrophies(params.unlockedTrophies)
    }
  }, [])

  function handleCloseExpModal() {
    setExpResult(null)
  }

  function handleCloseTrophyModal() {
    setUnlockedTrophies([])
  }

  // EXPモーダルが開いている間はEXPモーダルを優先し、閉じた後にトロフィーモーダルを表示する
  const shouldShowTrophyModal = expResult === null && unlockedTrophies.length > 0

  return (
    <RewardModalContext.Provider value={{ showRewards }}>
      {children}

      {expResult && (
        <ExpResultModal data={expResult} onClose={handleCloseExpModal} />
      )}

      {shouldShowTrophyModal && (
        <TrophyResultModal
          trophies={unlockedTrophies}
          onClose={handleCloseTrophyModal}
        />
      )}
    </RewardModalContext.Provider>
  )
}

export function useRewardModals(): RewardModalContextValue {
  const context = useContext(RewardModalContext)
  if (!context) {
    throw new Error("useRewardModals must be used within RewardModalProvider")
  }
  return context
}
