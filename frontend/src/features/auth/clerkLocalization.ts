import { jaJP } from "@clerk/localizations"

// Clerkのログイン・新規登録・ユーザーメニュー画面に適用する日本語カスタマイズ定義
export const tsumiQuestClerkLocalization = {
  ...jaJP,
  formFieldInputPlaceholder__signUpPassword: "パスワードを入力",
  signIn: {
    ...jaJP.signIn,
    start: {
      title: "ログイン",
      subtitle: "おかえりなさい！ゲームの記録を続けましょう",
      actionText: "アカウントをお持ちでないですか？",
      actionLink: "新規登録",
    },
  },
  signUp: {
    ...jaJP.signUp,
    start: {
      title: "新規登録",
      subtitle: "アカウントを作成してゲームの記録を始めましょう",
      actionText: "すでにアカウントをお持ちですか？",
      actionLink: "ログイン",
    },
  },
  userButton: {
    ...jaJP.userButton,
    action__signOut: "ログアウト",
  },
}
