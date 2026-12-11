import { Navigate, useSearchParams } from "react-router-dom"
import { SignIn, SignUp, useAuth } from "@clerk/clerk-react"
import { LoadingSpinner } from "../components/ui/LoadingSpinner"

// 未ログインユーザー向けのトップ画面（Clerkのログイン / 新規登録UIを表示）
// ログイン済みユーザーがアクセスした場合は自動的にゲーム一覧（/games）へ遷移する

export function HomePage() {
  const { isLoaded, isSignedIn } = useAuth()
  const [searchParams] = useSearchParams()

  if (!isLoaded) {
    return <LoadingSpinner message="認証状態を確認中..." />
  }

  if (isSignedIn) {
    return <Navigate to="/games" replace />
  }

  const isSignUpMode = searchParams.get("mode") === "signup"

  let authWidget = (
    <SignIn
      routing="virtual"
      signUpUrl="/?mode=signup"
      fallbackRedirectUrl="/games"
    />
  )
  if (isSignUpMode) {
    authWidget = (
      <SignUp
        routing="virtual"
        signInUrl="/"
        fallbackRedirectUrl="/games"
      />
    )
  }

  return (
    <main className="flex min-h-screen flex-col items-center justify-center bg-[#0f172a] px-4 py-12">
      <div className="mb-8 text-center">
        <img
          src="/images/TsumiQuest-logo2.png"
          alt="ツミクエスト"
          className="h-44 w-auto drop-shadow-[0_0_20px_rgba(0,229,255,0.4)]"
        />
      </div>

      {authWidget}
    </main>
  )
}
