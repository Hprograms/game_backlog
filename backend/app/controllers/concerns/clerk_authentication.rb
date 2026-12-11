# Clerkを使ったユーザー認証とアプリ内ユーザーの解決を行う共通モジュール
module ClerkAuthentication
  extend ActiveSupport::Concern

  included do
    include Clerk::Authenticatable

    before_action :authenticate_clerk_user!
    before_action :require_name_setup

    helper_method :clerk_authenticated?, :current_clerk_user, :current_user
  end

  # 現在のリクエストがClerkでログイン済みかを返す
  def clerk_authenticated?
    if clerk.nil?
      return false
    end

    if clerk.user?
      true
    else
      false
    end
  end

  # Clerk側のユーザーオブジェクトを返す（未ログイン時はnil）
  def current_clerk_user
    unless clerk_authenticated?
      return nil
    end

    @current_clerk_user ||= clerk.user
  end

  # ログイン中のClerkユーザーに紐づくアプリ内のUserレコードを返す
  def current_user
    if current_clerk_user.nil?
      return nil
    end

    @current_user ||= User.find_or_create_for_clerk!(current_clerk_user)
  end

  private

  # 初回ログイン時など、勇者名（name）が未設定のユーザーを名前設定画面へ誘導する
  def require_name_setup
    if current_user.present? && current_user.name.blank?
      redirect_to edit_profile_path
    end
  end

  # 未ログインユーザーのアクセスを制限する（HTMLはトップへ誘導、API/JSONは401を返す）
  def authenticate_clerk_user!
    if clerk_authenticated?
      return
    end

    respond_to do |format|
      format.html do
        redirect_to root_path, alert: "このページを表示するにはログインしてください"
      end
      format.any do
        head :unauthorized
      end
    end
  end
end
