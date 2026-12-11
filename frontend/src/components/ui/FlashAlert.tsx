// 操作結果の成功メッセージやエラーメッセージを表示する共通アラートバナー

interface FlashAlertProps {
  variant: "success" | "error"
  message: string
  onClose?: () => void
}

export function FlashAlert({ variant, message, onClose }: FlashAlertProps) {
  let colorClass = "border-emerald-400/50 bg-emerald-950/60 text-emerald-200"
  if (variant === "error") {
    colorClass = "border-red-400/50 bg-red-950/60 text-red-200"
  }

  return (
    <div
      role="alert"
      className={`mb-4 flex items-center justify-between gap-4 rounded-xl border px-4 py-3 text-sm font-medium shadow-lg backdrop-blur ${colorClass}`}
    >
      <span>{message}</span>
      {onClose && (
        <button
          type="button"
          onClick={onClose}
          className="rounded-md p-1 opacity-70 transition hover:opacity-100"
          aria-label="閉じる"
        >
          <span className="material-symbols-outlined text-base">close</span>
        </button>
      )}
    </div>
  )
}
