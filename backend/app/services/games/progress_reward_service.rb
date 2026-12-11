module Games
  # ゲーム保存後の「経験値付与・トロフィー解放・アクティビティ記録」を一元的に実行するサービス
  # モデルのafter_saveコールバック連鎖をなくし、処理の順番をこのクラスだけで追えるようにする
  class ProgressRewardService
    # 経験値の計算ルール定数
    EXP_PER_PLAY_MINUTE = 2
    TIMER_BONUS_RATE = 0.2
    CLEAR_BONUS_EXP = 5_000

    # 報酬処理の結果をまとめて返す構造体
    Result = Struct.new(:earned_exp_results, :newly_unlocked_trophies, keyword_init: true)

    def initialize(
      experience_awarder: Gamification::ExperienceAwarder.new,
      trophy_unlocker: Gamification::TrophyUnlocker.new,
      activity_recorder: Activities::Recorder.new
    )
      @experience_awarder = experience_awarder
      @trophy_unlocker = trophy_unlocker
      @activity_recorder = activity_recorder
    end

    # ゲーム保存直後に呼び出し、報酬付与・トロフィー判定・アクティビティ記録を順番に実行する
    def call(game:, used_timer: false)
      earned_exp_results = []
      total_awarded_exp = 0

      # 1. プレイ時間が増えた分の経験値（＋タイマーボーナス）を計算・記録する
      play_time_exp = award_play_time_exp(game, used_timer, earned_exp_results)
      total_awarded_exp += play_time_exp

      # 2. 新たにクリア済みになった場合のクリア報酬を計算・記録する
      clear_exp = award_clear_exp(game, earned_exp_results)
      total_awarded_exp += clear_exp

      # 3. 獲得した経験値があればユーザーへまとめて加算する（トロフィー判定は次ステップで1回だけ行う）
      if total_awarded_exp.positive?
        @experience_awarder.call(
          user: game.user,
          amount: total_awarded_exp,
          trigger_game: game,
          unlock_trophies: false
        )
      end

      # 4. 経験値獲得またはクリア関連の変更があれば、最後に1回だけトロフィー解放を判定する
      newly_unlocked_trophies = []
      if should_check_trophies?(game, total_awarded_exp)
        newly_unlocked_trophies = @trophy_unlocker.call(user: game.user, trigger_game: game)
      end

      # 5. 冒険の書（アクティブログ）を記録する
      record_game_activities(game)

      Result.new(
        earned_exp_results: earned_exp_results,
        newly_unlocked_trophies: newly_unlocked_trophies
      )
    end

    private

    # プレイ時間の増分に応じた経験値とタイマーボーナスを算出し、付与済み時間を更新する
    def award_play_time_exp(game, used_timer, earned_exp_results)
      unless game.saved_change_to_play_time?
        return 0
      end

      current_awarded = game.awarded_play_time || 0
      if game.play_time.blank? || game.play_time <= current_awarded
        return 0
      end

      added_minutes = game.play_time - current_awarded
      # コールバックを再発火させずに付与済みプレイ時間だけを記録する
      game.update_column(:awarded_play_time, game.play_time)

      base_exp = added_minutes * EXP_PER_PLAY_MINUTE
      earned_exp_results << { type: :play_time, minutes: added_minutes, exp: base_exp }

      total_exp = base_exp

      if used_timer
        # タイマー利用時は20%のボーナスを切り上げで付与（1分プレイでも最低1EXP保証）
        timer_bonus = (base_exp * TIMER_BONUS_RATE).ceil
        if timer_bonus.positive?
          earned_exp_results << { type: :timer_bonus, exp: timer_bonus }
          total_exp += timer_bonus
        end
      end

      total_exp
    end

    # 未付与のゲームがクリア済みになった場合のみ、クリア報酬EXPを1回だけ付与する
    def award_clear_exp(game, earned_exp_results)
      unless game.saved_change_to_status? && game.status == Game::STATUS_CLEARED
        return 0
      end

      # 同時リクエストによる二重付与を防ぐため、DB条件付きUPDATEで未付与→付与済みを排他的に更新する
      updated_count = Game.where(id: game.id, exp_awarded_for_clear: false)
                          .update_all(exp_awarded_for_clear: true)
      unless updated_count == 1
        return 0
      end

      # メモリ上のオブジェクトにも反映しておく
      game.exp_awarded_for_clear = true
      earned_exp_results << { type: :clear, exp: CLEAR_BONUS_EXP }
      CLEAR_BONUS_EXP
    end

    # トロフィー解放チェックを実行すべき変更があったかを判定する
    def should_check_trophies?(game, total_awarded_exp)
      if total_awarded_exp.positive?
        return true
      end

      if game.status != Game::STATUS_CLEARED
        return false
      end

      game.saved_change_to_status? ||
        game.saved_change_to_play_time? ||
        game.saved_change_to_genre?
    end

    # ゲームの状態変化に応じて「開始」「クリア」「レビュー」のアクティビティを記録する
    def record_game_activities(game)
      if game.saved_change_to_status? && game.status == Game::STATUS_PLAYING
        @activity_recorder.record_once(
          user: game.user,
          game: game,
          action_type: Activity::ACTION_STARTED
        )
      end

      if game.saved_change_to_status? && game.status == Game::STATUS_CLEARED
        @activity_recorder.record_once(
          user: game.user,
          game: game,
          action_type: Activity::ACTION_CLEARED
        )
      end

      if game.status == Game::STATUS_CLEARED && (game.saved_change_to_rating? || game.saved_change_to_memo?)
        @activity_recorder.record_or_touch_review(user: game.user, game: game)
      end
    end
  end
end
