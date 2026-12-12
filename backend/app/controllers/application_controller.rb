# 全コントローラーの基底クラス
# 認証処理は ClerkAuthentication Concern へ分離している
class ApplicationController < ActionController::Base
  include ClerkAuthentication
end
