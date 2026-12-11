import { useRef, type ChangeEvent, type MouseEvent } from "react"

// ゲームパッケージ画像の選択・プレビュー表示・クリアを担当する独立コンポーネント

interface PosterUploaderProps {
  previewUrl: string | null
  onSelectFile: (file: File, localPreviewUrl: string) => void
  onClear: () => void
}

export function PosterUploader({
  previewUrl,
  onSelectFile,
  onClear,
}: PosterUploaderProps) {
  const fileInputRef = useRef<HTMLInputElement | null>(null)

  function handleContainerClick() {
    if (fileInputRef.current) {
      fileInputRef.current.click()
    }
  }

  function handleClearClick(event: MouseEvent<HTMLButtonElement>) {
    event.preventDefault()
    event.stopPropagation()

    if (fileInputRef.current) {
      fileInputRef.current.value = ""
    }
    onClear()
  }

  function handleFileChange(event: ChangeEvent<HTMLInputElement>) {
    const selectedFile = event.target.files?.[0]
    if (!selectedFile) {
      return
    }

    const reader = new FileReader()
    reader.onload = () => {
      if (typeof reader.result === "string") {
        onSelectFile(selectedFile, reader.result)
      }
    }
    reader.readAsDataURL(selectedFile)
  }

  return (
    <div>
      <div
        role="button"
        tabIndex={0}
        onClick={handleContainerClick}
        onKeyDown={(event) => {
          if (event.key === "Enter" || event.key === " ") {
            event.preventDefault()
            handleContainerClick()
          }
        }}
        className="group relative mx-auto flex aspect-[3/4] max-w-[240px] cursor-pointer flex-col items-center justify-center overflow-hidden rounded-xl border border-dashed border-white/20 bg-slate-900/50 transition hover:border-cyan-400 hover:bg-cyan-400/5 md:max-w-none"
      >
        <button
          type="button"
          title="画像をクリア"
          aria-label="画像をクリア"
          onClick={handleClearClick}
          className="pointer-events-none absolute top-2 right-2 z-20 flex h-7 w-7 items-center justify-center rounded-full border border-white/20 bg-slate-900/75 text-white opacity-0 backdrop-blur transition group-hover:pointer-events-auto group-hover:opacity-100 hover:scale-110 hover:bg-red-500"
        >
          <span className="material-symbols-outlined text-base">close</span>
        </button>

        {previewUrl && (
          <img
            src={previewUrl}
            alt="パッケージ画像プレビュー"
            className="absolute inset-0 z-10 h-full w-full object-cover"
          />
        )}

        <div className="relative z-0 text-center">
          <span className="material-symbols-outlined mb-2 text-4xl text-slate-500">
            image
          </span>
          <div className="text-xs text-slate-400">画像をクリックして変更</div>
        </div>
      </div>

      <input
        ref={fileInputRef}
        type="file"
        accept="image/*"
        onChange={handleFileChange}
        className="hidden"
      />
    </div>
  )
}
