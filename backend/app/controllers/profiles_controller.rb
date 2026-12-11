# ユーザーの勇者名（プロフィール）を設定・変更するコントローラー
class ProfilesController < ApplicationController
  # 名前未設定のユーザーが無限リダイレクトにならないように名前設定チェックを除外する
  skip_before_action :require_name_setup

  def edit
    @user = current_user
  end

  def update
    @user = current_user

    if @user.update(user_params)
      redirect_to root_path, notice: "冒険の書に 名前を 刻んだ！"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def user_params
    params.require(:user).permit(:name)
  end
end
