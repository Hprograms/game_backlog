module Games
  # プレイタイマーで計測した時間とステータスを検証・保存し、報酬を計算するサービス
  class TimerRecorder
    # タイマーリクエストで受け付けるステータス値（英語・日本語の両方に対応）
    ALLOWED_STATUS_VALUES = [
      "backlog",
      "playing",
      "cleared",
      Game::STATUS_BACKLOG,
      Game::STATUS_PLAYING,
      Game::STATUS_CLEARED
    ].freeze

    CLEARED_STATUS_VALUES = [ "cleared", Game::STATUS_CLEARED ].freeze

    Result = Struct.new(
      :success,
      :error_message,
      :game,
      :previous_level,
      :previous_exp,
      :new_level,
      :new_exp,
      :earned_exp_results,
      :newly_unlocked_trophies,
      keyword_init: true
    ) do
      def success?
        success
      end
    end

    def initialize(reward_service: Games::ProgressRewardService.new)
      @reward_service = reward_service
    end

    # 計測時間（分）と任意のステータスを受け取り、ゲームに反映して報酬を返す
    def call(user:, game:, play_time_minutes:, status: nil)
      parsed_minutes = parse_minutes(play_time_minutes)
      if parsed_minutes.nil? || parsed_minutes.negative?
        return invalid_result(game)
      end

      unless valid_status?(status)
        return invalid_result(game)
      end

      previous_level = user.level
      previous_exp = user.exp

      current_play_time = game.play_time || 0
      game.play_time = current_play_time + parsed_minutes
      if cleared_status?(status)
        game.status = Game::STATUS_CLEARED
      end

      unless game.save
        return Result.new(
          success: false,
          error_message: game.errors.full_messages.to_sentence,
          game: game
        )
      end

      reward_result = @reward_service.call(game: game, used_timer: true)
      user.reload

      Result.new(
        success: true,
        error_message: nil,
        game: game,
        previous_level: previous_level,
        previous_exp: previous_exp,
        new_level: user.level,
        new_exp: user.exp,
        earned_exp_results: reward_result.earned_exp_results,
        newly_unlocked_trophies: reward_result.newly_unlocked_trophies
      )
    end

    private

    # 入力された分数を厳密に整数へ変換する（変換できない文字列などはnilを返す）
    def parse_minutes(raw_value)
      Integer(raw_value)
    rescue ArgumentError, TypeError
      nil
    end

    # ステータスが空または許可リスト内かを検証する
    def valid_status?(status)
      if status.blank?
        return true
      end

      ALLOWED_STATUS_VALUES.include?(status)
    end

    # クリア指定かどうかを判定する
    def cleared_status?(status)
      CLEARED_STATUS_VALUES.include?(status)
    end

    # バリデーションエラー用の失敗結果を返す
    def invalid_result(game)
      Result.new(
        success: false,
        error_message: nil,
        game: game
      )
    end
  end
end
