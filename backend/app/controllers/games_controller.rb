# ゲームのCRUD・IGDB検索・タイマー記録のリクエストを受け付けるコントローラー
# 保存や経験値・トロフィー計算の詳細は Games::SaveService / Games::TimerRecorder に委譲する
class GamesController < ApplicationController
  before_action :set_game, only: [ :show, :edit, :update, :destroy ]
  before_action :set_timer_game, only: [ :timer_update ]

  # 登録済みゲーム一覧と進捗サマリーを表示する
  def index
    load_index_data(params[:status])
  end

  # ゲーム詳細画面を表示する
  def show
  end

  # ゲーム新規登録フォームを表示する
  def new
    @game = current_user.games.build
  end

  # ゲームを新規登録し、獲得した報酬があればセッションへ保存して詳細画面へ遷移する
  def create
    save_result = Games::SaveService.new.create(
      user: current_user,
      attributes: game_params,
      igdb_image_url: params[:igdb_image_url],
      has_uploaded_image: uploaded_image_present?
    )
    @game = save_result.game

    if save_result.success?
      store_reward_session_data(save_result)
      redirect_to @game, notice: "ゲームを保存しました。"
    else
      render :new, status: :unprocessable_entity
    end
  end

  # ゲーム編集フォームを表示する
  def edit
  end

  # ゲーム情報を更新し、獲得した報酬があればセッションへ保存して詳細画面へ遷移する
  def update
    save_result = Games::SaveService.new.update(
      user: current_user,
      game: @game,
      attributes: game_params,
      igdb_image_url: params[:igdb_image_url],
      has_uploaded_image: uploaded_image_present?
    )

    if save_result.success?
      store_reward_session_data(save_result)
      redirect_to @game, notice: "ゲームを保存しました。"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # ゲームを削除して一覧画面へ戻る
  def destroy
    @game.destroy
    redirect_to games_path, notice: "削除しました！"
  end

  # フォームのサジェスト用にIGDB APIからゲーム候補を検索してJSONで返す
  def search
    if params[:query].present?
      results = External::IgdbClient.new.search(params[:query])
    else
      results = []
    end

    render json: results
  end

  # プレイタイマーの計測結果を反映し、Turbo Streamで一覧とリザルトモーダルを更新する
  def timer_update
    timer_result = Games::TimerRecorder.new.call(
      user: current_user,
      game: @game,
      play_time_minutes: params[:play_time_minutes],
      status: params[:status]
    )

    unless timer_result.success?
      if timer_result.error_message.present?
        return render plain: timer_result.error_message, status: :unprocessable_entity
      else
        return head :unprocessable_entity
      end
    end

    @previous_level = timer_result.previous_level
    @previous_exp = timer_result.previous_exp
    @new_level = timer_result.new_level
    @new_exp = timer_result.new_exp
    @earned_exp_results = timer_result.earned_exp_results
    @newly_unlocked_trophies = timer_result.newly_unlocked_trophies

    load_index_data(params[:filter_status])
    render :exp_result, formats: :turbo_stream
  end

  private

  # 一覧画面用のゲームリストとステータス別集計値を1回のGROUP BYクエリで取得する
  def load_index_data(status)
    user_games = current_user.games.with_attached_image.order(created_at: :desc)
    @filter_status = status

    if status.present?
      @games = user_games.where(status: status)
    else
      @games = user_games
    end

    counts_by_status = current_user.games.group(:status).count
    @cleared_count = counts_by_status.fetch(Game::STATUS_CLEARED, 0)
    @playing_count = counts_by_status.fetch(Game::STATUS_PLAYING, 0)
    @unplayed_count = counts_by_status.fetch(Game::STATUS_BACKLOG, 0)
    @total_count = counts_by_status.values.sum

    if @total_count.positive?
      @clear_rate = (@cleared_count * 100) / @total_count
    else
      @clear_rate = 0
    end
  end

  # リダイレクト後の画面で経験値・トロフィー獲得モーダルを出すためにセッションへ保存する
  def store_reward_session_data(save_result)
    if save_result.earned_exp_results.present?
      session[:exp_result_data] = {
        game_id: save_result.game.id,
        game_title: save_result.game.title,
        previous_level: save_result.previous_level,
        previous_exp: save_result.previous_exp,
        new_level: save_result.new_level,
        new_exp: save_result.new_exp,
        results: save_result.earned_exp_results
      }
    end

    if save_result.newly_unlocked_trophies.present?
      session[:unlocked_trophies_data] = save_result.newly_unlocked_trophies.map do |trophy|
        {
          name: trophy.name,
          code: trophy.code,
          description: trophy.description
        }
      end
    end
  end

  # ユーザー自身のゲームを取得する（見つからない場合は一覧画面へ戻す）
  def set_game
    @game = current_user.games.find_by(id: params[:id])
    if @game.nil?
      redirect_to games_path, alert: "ゲームが見つかりません"
    end
  end

  # タイマーAPI用にユーザー自身のゲームを取得する（見つからない場合は404を返す）
  def set_timer_game
    @game = current_user.games.find_by(id: params[:id])
    if @game.nil?
      head :not_found
    end
  end

  # フォームから画像ファイルが直接アップロードされているかを判定する
  def uploaded_image_present?
    params.dig(:game, :image).present?
  end

  # 許可するゲームパラメータを定義する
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
