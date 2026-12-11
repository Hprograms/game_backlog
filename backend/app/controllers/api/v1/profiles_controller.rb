module Api
  module V1
    # ユーザーの勇者名（プロフィール）を更新するAPIコントローラー
    class ProfilesController < BaseController
      # PATCH /api/v1/profile
      def update
        if current_user.update(profile_params)
          render json: {
            user: UserSerializer.new.serialize(current_user),
            message: "冒険の書に 名前を 刻んだ！"
          }
        else
          render json: {
            errors: current_user.errors.full_messages
          }, status: :unprocessable_entity
        end
      end

      private

      def profile_params
        params.require(:user).permit(:name)
      end
    end
  end
end
