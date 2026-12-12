module Api
  module V1
    # React向けJSON APIの全コントローラーが継承する基底クラス
    # ClerkのBearerトークン認証を前提とし、未認証時はClerkAuthentication経由で401 JSONを返す
    class BaseController < ApplicationController
      # JSON APIではBearerトークンで認証するためCSRFトークン検証を無効化する
      skip_forgery_protection
    end
  end
end
