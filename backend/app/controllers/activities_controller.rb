# 冒険の書（アクティブログ一覧）を表示するコントローラー
class ActivitiesController < ApplicationController
  PER_PAGE = 20

  # 発生日時の新しい順に20件ずつ履歴を取得する（ページ番号が1未満なら1に補正する）
  def index
    requested_page = params[:page].to_i
    if requested_page >= 1
      @page = requested_page
    else
      @page = 1
    end

    user_activities = current_user.activities
    offset_count = (@page - 1) * PER_PAGE

    @activities = user_activities
      .includes(:game)
      .order(occurred_at: :desc)
      .limit(PER_PAGE)
      .offset(offset_count)

    if user_activities.count > (@page * PER_PAGE)
      @next_page = @page + 1
    else
      @next_page = nil
    end
  end
end
