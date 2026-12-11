import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useState,
  type ReactNode,
} from "react"
import { useAuth } from "@clerk/clerk-react"
import { fetchCurrentUser } from "../../features/auth/api/fetchCurrentUser"
import type { UserProfile } from "../../types/models"

// ログイン中ユーザーのアプリ内プロフィール（名前・レベル・EXP）を全画面で共有するProvider

interface CurrentUserContextValue {
  user: UserProfile | null
  isLoading: boolean
  error: string | null
  setUser: (user: UserProfile | null) => void
  refreshUser: () => Promise<void>
}

const CurrentUserContext = createContext<CurrentUserContextValue | null>(null)

export function CurrentUserProvider({ children }: { children: ReactNode }) {
  const { isLoaded, isSignedIn, getToken } = useAuth()
  const [user, setUser] = useState<UserProfile | null>(null)
  const [isLoading, setIsLoading] = useState<boolean>(true)
  const [error, setError] = useState<string | null>(null)

  const refreshUser = useCallback(async () => {
    if (!isLoaded) {
      return
    }

    if (!isSignedIn) {
      setUser(null)
      setError(null)
      setIsLoading(false)
      return
    }

    setIsLoading(true)
    setError(null)

    try {
      const profile = await fetchCurrentUser(getToken)
      setUser(profile)
    } catch (caughtError) {
      if (caughtError instanceof Error) {
        setError(caughtError.message)
      } else {
        setError("ユーザー情報の取得に失敗しました。")
      }
    } finally {
      setIsLoading(false)
    }
  }, [isLoaded, isSignedIn, getToken])

  useEffect(() => {
    void refreshUser()
  }, [refreshUser])

  return (
    <CurrentUserContext.Provider
      value={{ user, isLoading, error, setUser, refreshUser }}
    >
      {children}
    </CurrentUserContext.Provider>
  )
}

export function useCurrentUser(): CurrentUserContextValue {
  const context = useContext(CurrentUserContext)
  if (!context) {
    throw new Error("useCurrentUser must be used within CurrentUserProvider")
  }
  return context
}
