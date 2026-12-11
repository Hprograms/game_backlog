# ゲーム保存・タイマー記録の結果から、経験値リザルトと獲得トロフィーをJSON整形するシリアライザー
class RewardSerializer
  def initialize(
    game_serializer: GameSerializer.new,
    level_calculator: Gamification::LevelCalculator.new
  )
    @game_serializer = game_serializer
    @level_calculator = level_calculator
  end

  # 経験値リザルトモーダル表示用のハッシュを返す（獲得がなく、0分表示指定でもない場合はnil）
  def serialize_exp_result(result, include_empty: false)
    if result.earned_exp_results.blank? && !include_empty
      return nil
    end

    serialized_game = @game_serializer.serialize(result.game)
    previous_progress = @level_calculator.progress(
      level: result.previous_level,
      exp: result.previous_exp
    )
    new_progress = @level_calculator.progress(
      level: result.new_level,
      exp: result.new_exp
    )

    {
      game_id: result.game.id,
      game_title: result.game.title,
      game_image_url: serialized_game[:image_url],
      previous_level: result.previous_level,
      previous_exp: result.previous_exp,
      previous_progress: previous_progress,
      new_level: result.new_level,
      new_exp: result.new_exp,
      new_progress: new_progress,
      results: result.earned_exp_results
    }
  end

  # 新規獲得したトロフィー配列をJSON形式に変換する
  def serialize_unlocked_trophies(trophies)
    Array(trophies).map do |trophy|
      {
        id: trophy.id,
        code: trophy.code,
        name: trophy.name,
        description: trophy.description,
        image_path: "/images/#{trophy.image_path}"
      }
    end
  end
end
