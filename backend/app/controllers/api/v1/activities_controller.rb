module Api
  module V1
    # 冒険の書（アクティブログ）をページネーション付きで返すAPIコントローラー
    class ActivitiesController < BaseController
      PER_PAGE = 20

      # GET /api/v1/activities?page=1
      def index
        requested_page = params[:page].to_i
        if requested_page >= 1
          page = requested_page
        else
          page = 1
        end

        user_activities = current_user.activities
        offset_count = (page - 1) * PER_PAGE

        records = user_activities
          .includes(:game)
          .order(occurred_at: :desc)
          .limit(PER_PAGE)
          .offset(offset_count)

        if user_activities.count > (page * PER_PAGE)
          next_page = page + 1
        else
          next_page = nil
        end

        serialized_activities = records.map { |activity| serialize_activity(activity) }

        render json: {
          activities: serialized_activities,
          page: page,
          next_page: next_page
        }
      end

      private

      # アクティビティ1件分をJSON形式に変換する
      def serialize_activity(activity)
        {
          id: activity.id,
          action_type: activity.action_type,
          game_id: activity.game_id,
          game_title: activity.game.title,
          occurred_at: activity.occurred_at.iso8601
        }
      end
    end
  end
end
