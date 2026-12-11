# トロフィー一覧画面を表示するコントローラー
class TrophiesController < ApplicationController
  # 全トロフィーをカテゴリ別に整理し、ユーザーの獲得状況と合わせて表示する
  def index
    @trophies = Trophy.order(:id)
    @trophy_categories = Trophy.grouped_by_category(@trophies)
    @unlocked_trophies_by_id = current_user.user_trophies.index_by(&:trophy_id)
  end
end
