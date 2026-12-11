import { Link } from "react-router-dom"
import { UserButton } from "@clerk/clerk-react"
import { useCurrentUser } from "../../app/providers/CurrentUserProvider"

// ログイン後の全画面上部に表示するナビゲーションヘッダー
// ツミクエストロゴ・トロフィー・冒険の書・勇者名・Clerkアカウントボタン・レベル進捗バーを表示する

export function Header() {
  const { user } = useCurrentUser()

  return (
    <header className="border-b border-white/10 bg-slate-950/90 backdrop-blur">
      <div className="mx-auto grid max-w-[1440px] grid-cols-[minmax(0,1fr)_auto] items-center gap-y-3 px-4 py-4 md:grid-cols-[minmax(0,1fr)_auto_minmax(0,1fr)] md:px-8">
        {/* ブランドロゴ */}
        <Link
          to="/games"
          className="group flex items-center gap-2.5 justify-self-start text-decoration-none"
        >
          <img
            src="/images/TsumiQuest-logo.png"
            alt="ロゴ"
            className="h-12 w-auto transition duration-200 group-hover:drop-shadow-[0_0_10px_rgba(0,229,255,0.6)]"
          />
          <span className="font-dot text-2xl tracking-widest text-slate-50 transition duration-200 group-hover:text-cyan-400 group-hover:drop-shadow-[0_0_12px_rgba(0,229,255,0.5)] sm:text-3xl">
            ツミクエスト
          </span>
        </Link>

        {/* 中央ナビゲーション（モバイル時は2段目中央に折り返す） */}
        <nav
          aria-label="メインメニュー"
          className="col-span-2 row-start-2 flex items-center justify-center gap-4 md:col-span-1 md:col-start-2 md:row-start-1"
        >
          <Link
            to="/trophies"
            className="inline-flex items-center gap-1.5 rounded-lg border border-slate-400/30 bg-cyan-400/5 px-4 py-2 text-slate-200 transition hover:border-cyan-400/50 hover:bg-cyan-400/10 hover:text-cyan-300"
          >
            <img
              src="/images/trophies/trophy.png"
              alt=""
              className="pixelated h-5 w-5 object-contain"
            />
            <span className="font-dot text-sm sm:text-base">トロフィー</span>
          </Link>

          <Link
            to="/activities"
            className="inline-flex items-center gap-1.5 rounded-lg border border-slate-400/30 bg-cyan-400/5 px-4 py-2 text-slate-200 transition hover:border-cyan-400/50 hover:bg-cyan-400/10 hover:text-cyan-300"
          >
            <img
              src="/images/adventures/book.png"
              alt=""
              className="pixelated h-5 w-5 object-contain"
            />
            <span className="font-dot text-sm sm:text-base">冒険の書</span>
          </Link>
        </nav>

        {/* 右側アカウント・レベル表示 */}
        <div className="col-start-2 row-start-1 flex items-center gap-3 justify-self-end md:col-start-3">
          {user && user.name && (
            <Link
              to="/profile"
              className="font-dot whitespace-nowrap text-sm text-slate-200 transition hover:text-cyan-300 sm:text-base"
            >
              {user.name}
            </Link>
          )}

          <div className="flex min-w-[44px] flex-col items-center">
            <UserButton afterSignOutUrl="/" />

            {user && (
              <div
                className="mt-1 w-full max-w-[52px]"
                title={`${user.level_progress.current_exp} / ${user.level_progress.required_exp} EXP`}
              >
                <div className="text-center text-[10px] font-bold leading-none text-white">
                  Lv.{user.level}
                </div>
                <div className="mt-1 h-1 overflow-hidden rounded-full bg-white/20">
                  <div
                    className="h-full bg-gradient-to-r from-cyan-400 to-violet-500 shadow-[0_0_5px_rgba(0,229,255,0.5)] transition-all duration-300"
                    style={{ width: `${user.level_progress.percentage}%` }}
                  />
                </div>
              </div>
            )}
          </div>
        </div>
      </div>
    </header>
  )
}
