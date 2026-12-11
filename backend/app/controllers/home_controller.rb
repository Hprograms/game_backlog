# ログイン前のトップ画面を表示するコントローラー
class HomeController < ApplicationController
  # 未ログインユーザー向けのトップ画面なので認証チェックを除外する
  skip_before_action :authenticate_clerk_user!

  def index
    if clerk_authenticated?
      redirect_to games_path
    end
  end
end
