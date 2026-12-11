import { RouterProvider } from "react-router-dom"
import { ClerkProvider } from "@clerk/clerk-react"
import { tsumiQuestClerkLocalization } from "../features/auth/clerkLocalization"
import { CurrentUserProvider } from "./providers/CurrentUserProvider"
import { RewardModalProvider } from "./providers/RewardModalProvider"
import { TimerProvider } from "./providers/TimerProvider"
import { appRouter } from "./router"

// ツミクエストReactアプリのルートコンポーネント
// 認証・ユーザー状態・リザルトモーダル・タイマー・ルーターを階層化して組み立てる

export function App() {
  const publishableKey = import.meta.env.VITE_CLERK_PUBLISHABLE_KEY

  if (!publishableKey) {
    return (
      <main className="flex min-h-screen items-center justify-center bg-[#0f172a] p-6 text-center text-slate-200">
        <div className="max-w-md rounded-2xl border border-red-400/40 bg-slate-900 p-6">
          <h1 className="mb-2 text-lg font-bold text-red-300">
            Clerkの公開キーが未設定です
          </h1>
          <p className="text-sm leading-relaxed text-slate-400">
            <code>frontend/.env</code> に{" "}
            <code>VITE_CLERK_PUBLISHABLE_KEY</code> を設定して再起動してください。
          </p>
        </div>
      </main>
    )
  }

  return (
    <ClerkProvider
      publishableKey={publishableKey}
      localization={tsumiQuestClerkLocalization}
    >
      <CurrentUserProvider>
        <RewardModalProvider>
          <TimerProvider>
            <RouterProvider router={appRouter} />
          </TimerProvider>
        </RewardModalProvider>
      </CurrentUserProvider>
    </ClerkProvider>
  )
}
