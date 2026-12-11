module Gamification
  # 経験値とレベルに関するすべての計算ルールをまとめたサービス
  class LevelCalculator
    # Lv.1〜99の間は「30 * level + 70」ずつ必要EXPが増え、Lv.100以降は一律3,000EXPになる
    LINEAR_LEVEL_CAP = 100
    MAX_LINEAR_LEVEL_STEPS = LINEAR_LEVEL_CAP - 1
    EXP_INCREASE_PER_LEVEL = 30
    BASE_EXP_OFFSET = 70
    POST_CAP_EXP_PER_LEVEL = 3_000

    # 現在のレベルから次のレベルに上がるために必要な経験値を返す
    def exp_required_for_next_level(current_level)
      if current_level < LINEAR_LEVEL_CAP
        (EXP_INCREASE_PER_LEVEL * current_level) + BASE_EXP_OFFSET
      else
        POST_CAP_EXP_PER_LEVEL
      end
    end

    # 指定したレベル（target_level）に到達するまでに必要な累計経験値を返す
    # 例: Lv.1到達 = 0EXP、Lv.2到達 = 100EXP、Lv.3到達 = 230EXP
    def total_exp_required_for_level(target_level)
      levels_before_target = [ target_level - 1, 0 ].max
      levels_up_to_cap = [ levels_before_target, MAX_LINEAR_LEVEL_STEPS ].min

      # Lv.1〜99の必要EXPの合計を、等差数列の和の公式「n(n+1)/2」で計算する
      # 各レベルの必要EXP = 30 * k + 70（k = 1..levels_up_to_cap）
      arithmetic_sum = EXP_INCREASE_PER_LEVEL * levels_up_to_cap * (levels_up_to_cap + 1) / 2
      base_offset_sum = BASE_EXP_OFFSET * levels_up_to_cap
      exp_through_cap = arithmetic_sum + base_offset_sum

      # Lv.100以降のレベル数 × 3,000EXP を加算する
      levels_after_cap = [ levels_before_target - MAX_LINEAR_LEVEL_STEPS, 0 ].max
      exp_after_cap = levels_after_cap * POST_CAP_EXP_PER_LEVEL

      exp_through_cap + exp_after_cap
    end

    # 累計経験値と現在レベルから、経験値加算後の新しいレベルを計算する
    def calculate_level_for_exp(current_level:, total_exp:)
      new_level = current_level
      while total_exp >= total_exp_required_for_level(new_level + 1)
        new_level += 1
      end
      new_level
    end

    # 現在レベル内での進捗率・現在EXP・必要EXP・残りEXPをまとめて計算する
    def progress(level:, exp:)
      required_exp = exp_required_for_next_level(level)
      total_exp_at_level_start = total_exp_required_for_level(level)
      exp_into_level = (exp - total_exp_at_level_start).clamp(0, required_exp)
      percentage = (exp_into_level * 100.0 / required_exp).round

      {
        percentage: percentage,
        current_exp: exp_into_level,
        required_exp: required_exp,
        remaining_exp: required_exp - exp_into_level
      }
    end
  end
end
