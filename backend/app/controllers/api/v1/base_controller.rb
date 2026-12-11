module Api
  module V1
    # React向けJSON APIの全コントローラーが継承する基底クラス
    # ClerkのBearerトークン認証を前提とし、未認証時はJSONで401を返す
    class BaseController < ApplicationController
      # JSON APIではBearerトークンで認証するためCSRFトークン検証を無効化する
      skip_forgery_protection

      # 名前未設定ユーザーへの誘導はReact側のルーターで行うためスキップする
      skip_before_action :require_name_setup

      # HTMLリダイレクト用のセッション読み出しはAPIでは不要なためスキップする
      skip_before_action :load_pending_reward_modals

      private

      # APIリクエストで未認証だった場合はJSONで401 Unauthorizedを返す
      def authenticate_clerk_user!
        if clerk_authenticated?
          return
        end

        render json: { error: "ログインしてください。" }, status: :unauthorized
      end
    end
  end
end
