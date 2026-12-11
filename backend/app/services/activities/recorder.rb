module Activities
  # 冒険の書（アクティブログ）への記録を一元管理するサービス
  class Recorder
    # 同じゲームに対して1回だけ記録するアクション（開始・クリア）を記録する
    def record_once(user:, game:, action_type:)
      if game.nil?
        return nil
      end

      if Activity.exists?(game_id: game.id, action_type: action_type)
        return nil
      end

      Activity.create!(
        user_id: user.id,
        game_id: game.id,
        action_type: action_type,
        occurred_at: Time.current
      )
    end

    # レビュー記録を作成する（すでに存在する場合は発生日時を最新に更新する）
    def record_or_touch_review(user:, game:)
      if game.nil?
        return nil
      end

      existing_activity = Activity.find_by(game_id: game.id, action_type: Activity::ACTION_REVIEWED)
      if existing_activity.present?
        existing_activity.update!(occurred_at: Time.current)
        return existing_activity
      end

      Activity.create!(
        user_id: user.id,
        game_id: game.id,
        action_type: Activity::ACTION_REVIEWED,
        occurred_at: Time.current
      )
    end

    # レベルアップやトロフィー獲得など、発生するたびに記録するアクションを作成する
    def record_event(user:, game:, action_type:)
      if game.nil?
        return nil
      end

      Activity.create!(
        user_id: user.id,
        game_id: game.id,
        action_type: action_type,
        occurred_at: Time.current
      )
    end
  end
end
