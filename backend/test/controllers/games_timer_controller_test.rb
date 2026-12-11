require "test_helper"

# GamesController#timer_update（タイマー計測結果の保存とTurbo Stream応答）を検証するテスト
class GamesTimerControllerTest < ActionDispatch::IntegrationTest
  self.fixture_table_names = []

  def setup
    @clerk_user = build_clerk_user("user_clerk_timer_test", "timer@example.com")
    @user = User.create!(
      email: "timer@example.com",
      clerk_user_id: @clerk_user.id,
      name: "テスト勇者"
    )
    @game = Game.create!(
      title: "ゼルダの伝説",
      platform: "Switch",
      genre: "アクション",
      status: Game::STATUS_BACKLOG,
      user: @user
    )

    Trophy.create!(code: "clear_1", name: "初クリア", description: "初めてゲームをクリアした")
    Trophy.create!(code: "level_10", name: "レベル10", description: "レベル10に到達した")
  end

  test "タイマーのプレイ時間を加算してEXPリザルトを返す" do
    with_clerk_session do
      post timer_update_game_path(@game),
        params: { play_time_minutes: 25 },
        as: :json,
        headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_response :success
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_equal 25, @game.reload.play_time
    assert_equal Game::STATUS_PLAYING, @game.status
    assert_equal 60, @user.reload.exp
    assert_includes response.body, 'action="append" targets="body"'
    assert_includes response.body, "タイマーボーナス"
    assert_includes response.body, "+ 10 EXP"
    assert_includes response.body, "計："

    response_fragment = Nokogiri::HTML.fragment(response.body)
    stats_template = response_fragment.at_css('turbo-stream[target="game-stats"] template')
    list_template = response_fragment.at_css('turbo-stream[target="games-list"] template')
    assert_equal %w[1 0 1 0], stats_template.css(".stat-value").map { |value| value.text.strip }
    assert_includes list_template.text, Game::STATUS_PLAYING
  end

  test "EXPを獲得しないタイマー記録でも0 EXPの内訳を表示する" do
    with_clerk_session do
      post timer_update_game_path(@game),
        params: { play_time_minutes: 0 },
        as: :json,
        headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_response :success
    assert_includes response.body, "プレイ時間ボーナス (0分)"
    assert_includes response.body, "+ 0 EXP"
    assert_includes response.body, "計："
  end

  test "1分のタイマー計測でも最低1EXPのボーナスが付与される" do
    with_clerk_session do
      post timer_update_game_path(@game),
        params: { play_time_minutes: 1 },
        as: :json,
        headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_response :success
    assert_equal Game::STATUS_PLAYING, @game.reload.status
    assert_equal 3, @user.reload.exp
    assert_includes response.body, "プレイ時間ボーナス (1分)"
    assert_includes response.body, "+ 1 EXP"
  end

  test "タイマーのクリア結果でプレイ時間とクリア状態を保存してEXPを付与する" do
    with_clerk_session do
      post timer_update_game_path(@game),
        params: { play_time_minutes: 10, status: "cleared" },
        as: :json,
        headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_response :success, response.body
    assert_equal 10, @game.reload.play_time
    assert_equal Game::STATUS_CLEARED, @game.status
    assert_equal 5_024, @user.reload.exp
    assert_includes response.body, "クリアボーナス"
    assert_includes response.body, "タイマーボーナス"
    assert_includes response.body, 'data-controller="trophy-result"'
    assert_includes response.body, "初クリア"
    assert_match %r{trophies/clears/clear_1-[^"]+\.png}, response.body
  end

  test "タイマー結果でゲーム一覧と件数を更新し、絞り込みから外れたカードを除く" do
    other_game = @user.games.create!(title: "別の未着手ゲーム", status: Game::STATUS_BACKLOG)

    with_clerk_session do
      post timer_update_game_path(@game, filter_status: Game::STATUS_BACKLOG),
        params: { play_time_minutes: 10, status: "cleared" },
        as: :json,
        headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_response :success
    assert_equal Game::STATUS_CLEARED, @game.reload.status

    response_fragment = Nokogiri::HTML.fragment(response.body)
    stats_template = response_fragment.at_css('turbo-stream[target="game-stats"] template')
    list_template = response_fragment.at_css('turbo-stream[target="games-list"] template')
    assert_equal %w[2 1 0 1], stats_template.css(".stat-value").map { |value| value.text.strip }
    assert_includes stats_template.text, "クリア済 (50%)"
    assert_includes list_template.text, other_game.title
    refute_includes list_template.to_html, "poster_game_#{@game.id}"
  end

  test "不正なタイマー結果は保存しない" do
    with_clerk_session do
      post timer_update_game_path(@game),
        params: { play_time_minutes: -1 },
        as: :json,
        headers: { "Accept" => "text/vnd.turbo-stream.html" }
      assert_response :unprocessable_entity

      post timer_update_game_path(@game),
        params: { play_time_minutes: "invalid" },
        as: :json,
        headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_response :unprocessable_entity
    assert_nil @game.reload.play_time
    assert_equal Game::STATUS_BACKLOG, @game.status
    assert_equal 0, @user.reload.exp
  end

  test "他人のゲームのタイマー結果は保存できない" do
    other_user = User.create!(email: "timer-other@example.com")
    other_game = Game.create!(title: "他人のゲーム", status: Game::STATUS_BACKLOG, user: other_user)

    with_clerk_session do
      post timer_update_game_path(other_game),
        params: { play_time_minutes: 10 },
        as: :json,
        headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_response :not_found
    assert_nil other_game.reload.play_time
    assert_equal Game::STATUS_BACKLOG, other_game.status
  end
end
