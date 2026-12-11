module Api
  module V1
    # カテゴリ別のトロフィー一覧とユーザーの獲得状況を返すAPIコントローラー
    class TrophiesController < BaseController
      # GET /api/v1/trophies
      def index
        all_trophies = Trophy.order(:id)
        grouped_categories = Trophy.grouped_by_category(all_trophies)
        unlocked_by_trophy_id = current_user.user_trophies.index_by(&:trophy_id)

        serialized_categories = grouped_categories.filter_map do |category|
          if category[:trophies].empty?
            next nil
          end

          serialize_category(category, unlocked_by_trophy_id)
        end

        render json: { categories: serialized_categories }
      end

      private

      # 1カテゴリ分の見出し・獲得件数・トロフィー配列をJSON形式に整形する
      def serialize_category(category, unlocked_by_trophy_id)
        trophies = category[:trophies].map do |trophy|
          user_trophy = unlocked_by_trophy_id[trophy.id]
          serialize_trophy(trophy, user_trophy)
        end

        unlocked_count = trophies.count { |entry| entry[:unlocked] }

        {
          id: category[:id],
          title: category[:title],
          unlocked_count: unlocked_count,
          total_count: trophies.size,
          trophies: trophies
        }
      end

      # トロフィー1件分の表示データをJSON形式に整形する
      def serialize_trophy(trophy, user_trophy)
        if user_trophy.present? && user_trophy.unlocked_at.present?
          unlocked_at = user_trophy.unlocked_at.iso8601
        else
          unlocked_at = nil
        end

        {
          id: trophy.id,
          code: trophy.code,
          name: trophy.name,
          description: trophy.description,
          image_path: "/images/#{trophy.image_path}",
          unlocked: user_trophy.present?,
          unlocked_at: unlocked_at
        }
      end
    end
  end
end
