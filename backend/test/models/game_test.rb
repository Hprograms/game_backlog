require "test_helper"

# Gameモデル自身の責務（バリデーション・時間変換・ステータス自動昇格・初回報酬済みマーク）を検証するテスト
class GameTest < ActiveSupport::TestCase
  self.fixture_table_names = []

  setup do
    @user = User.create!(email: "game-test@example.com")
    @game = @user.games.create!(title: "Test Game", status: Game::STATUS_PLAYING, play_time: 30)
  end

  test "プレイ時間を時間と分で読み書きする" do
    assert_equal 0, @game.play_time_hours
    assert_equal 30, @game.play_time_minutes

    @game.update!(play_time_hours: "2", play_time_minutes: "10")

    assert_equal 130, @game.reload.play_time
    assert_equal 2, @game.play_time_hours
    assert_equal 10, @game.play_time_minutes
  end

  test "プレイ時間がnilなら時間と分の仮想属性もnilを返す" do
    game = @user.games.build(title: "No play time", status: Game::STATUS_BACKLOG)

    assert_nil game.play_time_hours
    assert_nil game.play_time_minutes
  end

  test "未着手ゲームのプレイ時間が1分以上になるとプレイ中に更新する" do
    game = @user.games.create!(title: "Backlog Game", status: Game::STATUS_BACKLOG)

    game.update!(play_time: 1)

    assert_equal Game::STATUS_PLAYING, game.reload.status
  end

  test "未着手ゲームのプレイ時間が0分なら未着手のままにする" do
    game = @user.games.create!(title: "Zero Time Game", status: Game::STATUS_BACKLOG)

    game.update!(play_time: 0)

    assert_equal Game::STATUS_BACKLOG, game.reload.status
  end

  test "プレイ時間を過去の記録より減らせない" do
    assert_not @game.update(play_time: 29)

    assert_equal 30, @game.reload.play_time
    assert_includes @game.errors[:base], "プレイ時間を現在の記録より減らすことはできません"
  end

  test "新規登録時のプレイ時間とクリア状態は初期から報酬付与済みとしてマークされる" do
    game = @user.games.create!(title: "Legacy game", status: Game::STATUS_CLEARED, play_time: 30)

    assert_equal 30, game.awarded_play_time
    assert game.exp_awarded_for_clear
  end

  test "プレイ中で新規登録した場合はプレイ時間のみ初期値となり、クリア報酬フラグは未付与のままになる" do
    game = @user.games.create!(title: "Active game", status: Game::STATUS_PLAYING, play_time: 10)

    assert_equal 10, game.awarded_play_time
    assert_not game.exp_awarded_for_clear
  end
end
