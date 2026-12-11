import type { ReactNode } from "react"
import { Navigate, useLocation } from "react-router-dom"
import { useAuth } from "@clerk/clerk-react"
import { useCurrentUser } from "../../../app/providers/CurrentUserProvider"
import { LoadingSpinner } from "../../../components/ui/LoadingSpinner"

// ログインが必要な画面を守るガードコンポーネント
// 未ログインならトップ画面へ、勇者名が未設定ならプロフィール設定画面へ誘導する

interface AuthGuardProps {
  children: ReactNode
  allowBlankName?: boolean
}

export function AuthGuard({ children, allowBlankName = false }: AuthGuardProps) {
  const { isLoaded, isSignedIn } = useAuth()
  const { user, isLoading, error, refreshUser } = useCurrentUser()
  const location = useLocation()

  if (!isLoaded || isLoading) {
    return <LoadingSpinner message="冒険のデータを読み込み中..." />
  }

  if (!isSignedIn) {
    return <Navigate to="/" replace state={{ from: location.pathname }} />
  }

  if (error) {
    return (
      <div className="mx-auto mt-16 max-w-md rounded-2xl border border-red-400/40 bg-slate-900/90 p-6 text-center">
        <p className="text-sm text-red-300">{error}</p>
        <button
          type="button"
          onClick={() => void refreshUser()}
          className="mt-4 rounded-lg bg-violet-600 px-4 py-2 text-sm font-semibold text-white transition hover:bg-violet-500"
        >
          再読み込み
        </button>
      </div>
    )
  }

  if (!user) {
    return <LoadingSpinner message="ユーザー情報を確認中..." />
  }

  // 初回ログイン時など、勇者名が未設定の場合はプロフィール設定画面へ強制誘導する
  const hasUserName = Boolean(user.name && user.name.trim().length > 0)
  if (!allowBlankName && !hasUserName) {
    return <Navigate to="/profile" replace />
  }

  return <>{children}</>
}
