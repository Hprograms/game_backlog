module Gamification
  # ユーザーへ経験値を加算し、レベルアップ処理とアクティビティ記録を行うサービス
  class ExperienceAwarder
    def initialize(
      level_calculator: LevelCalculator.new,
      trophy_unlocker: TrophyUnlocker.new,
      activity_recorder: Activities::Recorder.new
    )
      @level_calculator = level_calculator
      @trophy_unlocker = trophy_unlocker
      @activity_recorder = activity_recorder
    end

    # 指定された経験値を加算する（排他ロックを取り、同時更新によるEXP欠損を防ぐ）
    # 戻り値として今回新たに獲得したトロフィーの配列を返す
    def call(user:, amount:, trigger_game: nil, unlock_trophies: true)
      user.with_lock do
        total_exp = user.exp + amount
        new_level = @level_calculator.calculate_level_for_exp(
          current_level: user.level,
          total_exp: total_exp
        )
        leveled_up = (new_level > user.level)

        user.update!(exp: total_exp, level: new_level)

        if leveled_up
          @activity_recorder.record_event(
            user: user,
            game: trigger_game,
            action_type: Activity::ACTION_LEVEL_UP
          )
        end

        if unlock_trophies
          @trophy_unlocker.call(user: user, trigger_game: trigger_game)
        else
          []
        end
      end
    end
  end
end
