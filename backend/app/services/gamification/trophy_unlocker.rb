module Gamification
  # ユーザーの達成状況を集計し、条件を満たした未獲得トロフィーを解放するサービス
  class TrophyUnlocker
    MINUTES_PER_HOUR = 60

    # レベル到達系トロフィーの条件（トロフィーコード => 必要レベル）
    LEVEL_THRESHOLDS = {
      "level_10" => 10,
      "level_30" => 30,
      "level_50" => 50,
      "level_100" => 100
    }.freeze

    # クリア本数系トロフィーの条件（トロフィーコード => 必要クリア本数）
    CLEAR_COUNT_THRESHOLDS = {
      "clear_1" => 1,
      "clear_10" => 10,
      "clear_30" => 30,
      "clear_50" => 50
    }.freeze

    # プレイ時間系トロフィーの条件（分単位）
    SINGLE_GAME_PLAY_TIME_CODE = "play_time_100".freeze
    SINGLE_GAME_PLAY_TIME_MINUTES = 100 * MINUTES_PER_HOUR
    TOTAL_PLAY_TIME_CODE = "total_play_time_500".freeze
    TOTAL_PLAY_TIME_MINUTES = 500 * MINUTES_PER_HOUR

    # ジャンル別クリア数トロフィーの条件（トロフィーコード => { ジャンル名, 必要本数 }）
    GENRE_THRESHOLDS = {
      "genre_rpg_5" => { genre: "RPG", required_count: 5 },
      "genre_action_5" => { genre: "アクション", required_count: 5 }
    }.freeze

    def initialize(activity_recorder: Activities::Recorder.new)
      @activity_recorder = activity_recorder
    end

    # 条件を満たしている未獲得トロフィーをすべて付与し、今回新しく獲得したTrophyの配列を返す
    def call(user:, trigger_game: nil)
      eligible_codes = collect_eligible_codes(user)
      if eligible_codes.empty?
        return []
      end

      owned_trophy_ids = user.user_trophies.pluck(:trophy_id)
      trophies_by_code = Trophy.where(code: eligible_codes).index_by(&:code)
      newly_unlocked = []

      eligible_codes.each do |code|
        trophy = trophies_by_code[code]
        if trophy.nil?
          raise ActiveRecord::RecordNotFound, "Trophy with code '#{code}' not found"
        end

        if owned_trophy_ids.include?(trophy.id)
          next
        end

        user.user_trophies.create!(trophy: trophy, unlocked_at: Time.current)
        @activity_recorder.record_event(
          user: user,
          game: trigger_game,
          action_type: Activity::ACTION_TROPHY_UNLOCKED
        )
        newly_unlocked << trophy
      end

      newly_unlocked
    end

    private

    # ユーザーの現在のレベルとクリア済みゲーム実績から、達成済みのトロフィーコード一覧を集める
    def collect_eligible_codes(user)
      stats = aggregate_cleared_game_stats(user)
      eligible_codes = []

      # 1. レベル到達トロフィー
      LEVEL_THRESHOLDS.each do |code, required_level|
        if user.level >= required_level
          eligible_codes << code
        end
      end

      # 2. クリア本数トロフィー
      CLEAR_COUNT_THRESHOLDS.each do |code, required_count|
        if stats[:cleared_count] >= required_count
          eligible_codes << code
        end
      end

      # 3. プレイ時間トロフィー（クリア済みゲームのみを対象にする）
      if stats[:has_long_single_clear]
        eligible_codes << SINGLE_GAME_PLAY_TIME_CODE
      end

      if stats[:total_play_time] >= TOTAL_PLAY_TIME_MINUTES
        eligible_codes << TOTAL_PLAY_TIME_CODE
      end

      # 4. ジャンル別クリア数トロフィー
      GENRE_THRESHOLDS.each do |code, condition|
        genre_cleared_count = stats[:cleared_counts_by_genre].fetch(condition[:genre], 0)
        if genre_cleared_count >= condition[:required_count]
          eligible_codes << code
        end
      end

      eligible_codes
    end

    # トロフィー判定に必要な「クリア済みゲーム」の集計値をまとめて取得する
    def aggregate_cleared_game_stats(user)
      cleared_games = user.games.where(status: Game::STATUS_CLEARED)
      cleared_counts_by_genre = cleared_games.group(:genre).count

      {
        cleared_counts_by_genre: cleared_counts_by_genre,
        cleared_count: cleared_counts_by_genre.values.sum,
        total_play_time: cleared_games.sum(:play_time),
        has_long_single_clear: cleared_games.where("play_time >= ?", SINGLE_GAME_PLAY_TIME_MINUTES).exists?
      }
    end
  end
end
