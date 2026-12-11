module Api
  module V1
    # ログイン中ユーザー自身のプロフィール・レベル情報を返すAPIコントローラー
    class MeController < BaseController
      # GET /api/v1/me
      def show
        render json: {
          user: UserSerializer.new.serialize(current_user)
        }
      end
    end
  end
end
