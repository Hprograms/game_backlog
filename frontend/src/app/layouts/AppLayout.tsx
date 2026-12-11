import { Outlet } from "react-router-dom"
import { Header } from "../../components/layout/Header"

// ログイン後の通常画面で共通して使用するレイアウト（ヘッダー＋中央コンテナ）

export function AppLayout() {
  return (
    <div className="min-h-screen bg-[#0f172a] text-slate-50">
      <Header />
      <main className="mx-auto max-w-[1440px] px-4 pt-6 pb-16 md:px-8">
        <Outlet />
      </main>
    </div>
  )
}
