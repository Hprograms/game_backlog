// Rails JSON APIとの通信を共通化するクライアント関数群

export type TokenGetter = () => Promise<string | null>

// API通信エラー時にステータスコードと複数エラーメッセージを保持する例外クラス
export class ApiError extends Error {
  status: number
  errors: string[]

  constructor(message: string, status: number, errors: string[] = []) {
    super(message)
    this.name = "ApiError"
    this.status = status
    this.errors = errors
  }
}

interface ApiRequestOptions {
  method?: "GET" | "POST" | "PATCH" | "PUT" | "DELETE"
  body?: unknown
  formData?: FormData
  getToken: TokenGetter
  signal?: AbortSignal
}

// 環境変数で指定されたAPIベースURLとパスを結合する
function buildApiUrl(path: string): string {
  const baseUrl = (import.meta.env.VITE_API_BASE_URL || "").replace(/\/$/, "")
  return `${baseUrl}${path}`
}

// Rails APIへ認証ヘッダー付きのリクエストを送信し、JSONレスポンスを返す
export async function apiRequest<T>(
  path: string,
  options: ApiRequestOptions
): Promise<T> {
  const headers: Record<string, string> = {
    Accept: "application/json",
  }

  // Clerkのセッショントークンを取得してAuthorizationヘッダーへ付与する
  const token = await options.getToken()
  if (token) {
    headers["Authorization"] = `Bearer ${token}`
  }

  let requestBody: BodyInit | undefined = undefined
  if (options.formData) {
    // FormData送信時はブラウザにboundary付きContent-Typeを自動設定させる
    requestBody = options.formData
  } else if (options.body !== undefined) {
    headers["Content-Type"] = "application/json"
    requestBody = JSON.stringify(options.body)
  }

  const response = await fetch(buildApiUrl(path), {
    method: options.method || "GET",
    headers: headers,
    body: requestBody,
    credentials: "include",
    signal: options.signal,
  })

  if (response.status === 204) {
    return undefined as T
  }

  const responseText = await response.text()
  const parsedBody = parseJsonSafely(responseText)

  if (!response.ok) {
    const errorMessage = extractErrorMessage(parsedBody, response.status)
    const errorList = extractErrorList(parsedBody)
    throw new ApiError(errorMessage, response.status, errorList)
  }

  return parsedBody as T
}

// JSONパースに失敗しても例外で落ちないように安全に変換する
function parseJsonSafely(rawText: string): Record<string, unknown> | null {
  if (!rawText) {
    return null
  }

  try {
    return JSON.parse(rawText) as Record<string, unknown>
  } catch {
    return null
  }
}

// サーバーからのエラーレスポンスから表示用のメッセージを取り出す
function extractErrorMessage(
  parsedBody: Record<string, unknown> | null,
  status: number
): string {
  if (parsedBody && typeof parsedBody.error === "string") {
    return parsedBody.error
  }

  if (parsedBody && Array.isArray(parsedBody.errors) && parsedBody.errors.length > 0) {
    return String(parsedBody.errors[0])
  }

  return `通信エラーが発生しました（ステータス: ${status}）`
}

// バリデーションエラー一覧（文字列配列）を取り出す
function extractErrorList(parsedBody: Record<string, unknown> | null): string[] {
  if (parsedBody && Array.isArray(parsedBody.errors)) {
    return parsedBody.errors.map((entry) => String(entry))
  }

  return []
}
