// 画面読み込み中に表示する共通ローディングスピナー

interface LoadingSpinnerProps {
  message?: string
}

export function LoadingSpinner({ message = "読み込み中..." }: LoadingSpinnerProps) {
  return (
    <div className="flex flex-col items-center justify-center py-16 text-slate-300">
      <div
        className="h-10 w-10 animate-spin rounded-full border-4 border-cyan-400/30 border-t-cyan-400"
        role="status"
        aria-label={message}
      />
      <p className="mt-4 text-sm tracking-wide text-slate-400">{message}</p>
    </div>
  )
}
