# Clerkを使ったユーザー認証とアプリ内ユーザーの解決を行う共通モジュール
module ClerkAuthentication
  extend ActiveSupport::Concern

  included do
    include Clerk::Authenticatable

    before_action :authenticate_clerk_user!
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

  # 未ログインユーザーのAPIアクセスを拒否し、401 UnauthorizedをJSONで返す
  def authenticate_clerk_user!
    if clerk_authenticated?
      return
    end

    render json: { error: "ログインしてください。" }, status: :unauthorized
  end
end
