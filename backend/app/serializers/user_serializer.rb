# Userモデルをフロントエンド向けJSONハッシュへ整形するシリアライザー
class UserSerializer
  def initialize(level_calculator: Gamification::LevelCalculator.new)
    @level_calculator = level_calculator
  end

  # ユーザーの基本情報・レベル・現在レベル内の経験値進捗をまとめて返す
  def serialize(user)
    progress = @level_calculator.progress(level: user.level, exp: user.exp)

    {
      id: user.id,
      name: user.name,
      email: user.email,
      level: user.level,
      exp: user.exp,
      level_progress: progress
    }
  end
end
