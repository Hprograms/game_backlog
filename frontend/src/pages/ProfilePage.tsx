import { useEffect, useState, type FormEvent } from "react"
import { Link, useNavigate } from "react-router-dom"
import { useAuth } from "@clerk/clerk-react"
import { useCurrentUser } from "../app/providers/CurrentUserProvider"
import { MAX_USER_NAME_LENGTH } from "../constants/gameOptions"
import { updateProfile } from "../features/profile/api/updateProfile"
import { ApiError } from "../lib/apiClient"

// 初回ログイン時の勇者名登録・および既存の勇者名変更を行うプロフィール画面
// ナビゲーションバーを表示せず、RPGの名前入力画面風の集中レイアウトにする

export function ProfilePage() {
  const { getToken } = useAuth()
  const { user, setUser } = useCurrentUser()
  const navigate = useNavigate()

  const [name, setName] = useState<string>(user?.name || "")
  const [errors, setErrors] = useState<string[]>([])
  const [isSubmitting, setIsSubmitting] = useState<boolean>(false)

  useEffect(() => {
    if (user?.name) {
      setName(user.name)
    }
  }, [user?.name])

  const hasExistingName = Boolean(user?.name && user.name.trim().length > 0)

  let submitButtonLabel = "この なまえで はじめる"
  if (hasExistingName) {
    submitButtonLabel = "へんこうする"
  }
  if (isSubmitting) {
    submitButtonLabel = "ほぞんちゅう..."
  }

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    setIsSubmitting(true)
    setErrors([])

    try {
      const response = await updateProfile(name, getToken)
      setUser(response.user)
      navigate("/games", {
        replace: true,
        state: { notice: response.message },
      })
    } catch (caughtError) {
      if (caughtError instanceof ApiError && caughtError.errors.length > 0) {
        setErrors(caughtError.errors)
      } else if (caughtError instanceof Error) {
        setErrors([caughtError.message])
      } else {
        setErrors(["名前の更新に失敗しました。"])
      }
    } finally {
      setIsSubmitting(false)
    }
  }

  return (
    <main className="flex min-h-screen items-center justify-center bg-[#0f172a] px-4 py-10">
      <section className="w-full max-w-[38rem] rounded-2xl border border-cyan-300/30 bg-slate-900/90 px-6 py-10 text-center shadow-[0_0_2rem_rgba(6,182,212,0.12)] sm:px-8 sm:py-12">
        <div className="mx-auto max-w-[27rem]">
          <span
            aria-hidden="true"
            className="material-symbols-outlined mb-4 text-5xl text-cyan-300 drop-shadow-[0_0_12px_rgba(103,232,249,0.5)]"
          >
            person
          </span>

          <h1 className="font-dot mb-8 text-xl font-bold tracking-wider text-slate-50 sm:text-2xl">
            あなたの なまえを おしえてください
          </h1>

          {errors.length > 0 && (
            <div role="alert" className="mb-4 text-sm text-red-300">
              {errors.map((message, index) => (
                <p key={`${message}-${index}`} className="mb-1">
                  {message}
                </p>
              ))}
            </div>
          )}

          <form
            onSubmit={(event) => void handleSubmit(event)}
            className="grid gap-3.5 text-left"
          >
            <label
              htmlFor="profile-name-input"
              className="text-sm font-semibold text-slate-300"
            >
              なまえ
            </label>

            <input
              id="profile-name-input"
              type="text"
              maxLength={MAX_USER_NAME_LENGTH}
              autoFocus
              autoComplete="nickname"
              value={name}
              onChange={(event) => setName(event.target.value)}
              className="min-h-[3rem] w-full rounded-lg border border-slate-400/40 bg-slate-950/80 px-4 text-base text-slate-50 outline-none transition focus:border-cyan-300 focus:ring-2 focus:ring-cyan-300/20"
            />

            <div className="mt-3 flex items-center justify-center gap-4">
              {hasExistingName && (
                <Link
                  to="/games"
                  className="text-sm text-slate-400 transition hover:text-slate-200 hover:underline"
                >
                  もどる
                </Link>
              )}

              <button
                type="submit"
                disabled={isSubmitting}
                className="min-h-[3rem] rounded-lg border border-cyan-300 bg-gradient-to-br from-cyan-600 to-indigo-600 px-6 text-sm font-bold tracking-wider text-white transition hover:-translate-y-0.5 hover:brightness-110 disabled:opacity-60"
              >
                {submitButtonLabel}
              </button>
            </div>
          </form>
        </div>
      </section>
    </main>
  )
}
