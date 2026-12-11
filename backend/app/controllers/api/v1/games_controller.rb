module Api
  module V1
    # ゲームのCRUD・IGDB検索・タイマー計測記録を提供するJSON APIコントローラー
    class GamesController < BaseController
      before_action :set_game, only: [ :show, :update, :destroy, :timer_update ]

      # GET /api/v1/games
      def index
        user_games = current_user.games.with_attached_image.order(created_at: :desc)
        if params[:status].present?
          filtered_games = user_games.where(status: params[:status])
        else
          filtered_games = user_games
        end

        game_serializer = GameSerializer.new
        serialized_games = filtered_games.map { |game| game_serializer.serialize(game) }

        render json: {
          games: serialized_games,
          stats: build_stats
        }
      end

      # GET /api/v1/games/:id
      def show
        render json: {
          game: GameSerializer.new.serialize(@game)
        }
      end

      # POST /api/v1/games
      def create
        save_result = Games::SaveService.new.create(
          user: current_user,
          attributes: game_params,
          igdb_image_url: params[:igdb_image_url],
          has_uploaded_image: uploaded_image_present?
        )

        if save_result.success?
          render_save_response(save_result, status: :created)
        else
          render json: { errors: save_result.game.errors.full_messages }, status: :unprocessable_entity
        end
      end

      # PATCH /api/v1/games/:id
      def update
        save_result = Games::SaveService.new.update(
          user: current_user,
          game: @game,
          attributes: game_params,
          igdb_image_url: params[:igdb_image_url],
          has_uploaded_image: uploaded_image_present?
        )

        if save_result.success?
          render_save_response(save_result, status: :ok)
        else
          render json: { errors: save_result.game.errors.full_messages }, status: :unprocessable_entity
        end
      end

      # DELETE /api/v1/games/:id
      def destroy
        @game.destroy
        head :no_content
      end

      # GET /api/v1/games/search?query=...
      def search
        if params[:query].present?
          results = External::IgdbClient.new.search(params[:query])
        else
          results = []
        end

        render json: { results: results }
      end

      # POST /api/v1/games/:id/timer_update
      def timer_update
        timer_result = Games::TimerRecorder.new.call(
          user: current_user,
          game: @game,
          play_time_minutes: params[:play_time_minutes],
          status: params[:status]
        )

        unless timer_result.success?
          error_message = timer_result.error_message || "プレイ記録のパラメータが不正です。"
          return render json: { error: error_message }, status: :unprocessable_entity
        end

        reward_serializer = RewardSerializer.new
        render json: {
          game: GameSerializer.new.serialize(timer_result.game),
          user: UserSerializer.new.serialize(current_user),
          stats: build_stats,
          exp_result: reward_serializer.serialize_exp_result(timer_result, include_empty: true),
          unlocked_trophies: reward_serializer.serialize_unlocked_trophies(timer_result.newly_unlocked_trophies)
        }
      end

      private

      # ユーザー所有のゲームを取得する（存在しない・他人のゲームなら404を返す）
      def set_game
        @game = current_user.games.with_attached_image.find_by(id: params[:id])
        if @game.nil?
          render json: { error: "ゲームが見つかりません。" }, status: :not_found
        end
      end

      # 作成・更新成功時の共通レスポンス（ゲーム情報・ユーザー最新状態・報酬結果）を返す
      def render_save_response(save_result, status:)
        reward_serializer = RewardSerializer.new
        render json: {
          game: GameSerializer.new.serialize(save_result.game),
          user: UserSerializer.new.serialize(current_user),
          exp_result: reward_serializer.serialize_exp_result(save_result, include_empty: false),
          unlocked_trophies: reward_serializer.serialize_unlocked_trophies(save_result.newly_unlocked_trophies)
        }, status: status
      end

      # ステータス別の件数とクリア率を1回のクエリで集計する
      def build_stats
        counts_by_status = current_user.games.group(:status).count
        cleared_count = counts_by_status.fetch(Game::STATUS_CLEARED, 0)
        playing_count = counts_by_status.fetch(Game::STATUS_PLAYING, 0)
        unplayed_count = counts_by_status.fetch(Game::STATUS_BACKLOG, 0)
        total_count = counts_by_status.values.sum

        if total_count.positive?
          clear_rate = (cleared_count * 100) / total_count
        else
          clear_rate = 0
        end

        {
          total_count: total_count,
          unplayed_count: unplayed_count,
          playing_count: playing_count,
          cleared_count: cleared_count,
          clear_rate: clear_rate
        }
      end

      def uploaded_image_present?
        params.dig(:game, :image).present?
      end

      def game_params
        params.require(:game).permit(
          :title,
          :platform,
          :genre,
          :status,
          :memo,
          :rating,
          :purchased_at,
          :image,
          :play_time,
          :play_time_hours,
          :play_time_minutes,
          :started_at,
          :finished_at,
          :igdb_rating,
          :developer,
          :description
        )
      end
    end
  end
end
