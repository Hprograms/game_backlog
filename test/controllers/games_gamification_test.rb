require "test_helper"

# ゲームの作成・更新に伴うEXPリザルトモーダル・トロフィー獲得モーダル連携を検証するテスト
class GamesGamificationTest < ActionDispatch::IntegrationTest
  self.fixture_table_names = []

  def setup
    @clerk_user = build_clerk_user("user_clerk_gamification_test", "gamification@example.com")
    @user = User.create!(
      email: "gamification@example.com",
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
    Trophy.create!(code: "clear_10", name: "十番勝負", description: "ゲームを10本クリアした")
    Trophy.create!(code: "level_10", name: "レベル10", description: "レベル10に到達した")
  end

  test "EXP獲得時に詳細画面で日本語リザルトモーダルを表示し、表示後はセッションから消去する" do
    with_clerk_session do
      patch game_path(@game), params: { game: { play_time: 2 } }, as: :turbo_stream
      assert_redirected_to game_path(@game)
      follow_redirect!
    end

    assert_response :success
    assert_includes response.body, 'data-controller="exp-result"'
    assert_includes response.body, 'data-exp-result-target="levelText"'
    assert_includes response.body, 'data-exp-result-target="bar"'
    assert_includes response.body, 'data-exp-result-target="levelUpLogo" hidden'
    assert_select "button.exp-result-close[data-exp-result-target='closeButton'][hidden]"
    assert_includes response.body, "cracker-left"
    assert_includes response.body, "cracker-right"
    assert_includes response.body, "exp_results/levelup"
    assert_includes response.body, "プレイ時間ボーナス"
    assert_includes response.body, "計："
    assert_includes response.body, "冒 険 の 成 果"
    assert_includes response.body, "4 EXP"
    assert_nil session[:exp_result_data]
  end

  test "ゲーム更新で新たに獲得したトロフィーをセッションに保存し、詳細画面でモーダル表示する" do
    with_clerk_session do
      patch game_path(@game), params: { game: { status: Game::STATUS_CLEARED } }
    end

    assert_redirected_to game_path(@game)
    assert_equal [
      { name: "レベル10", code: "level_10", description: "レベル10に到達した" },
      { name: "初クリア", code: "clear_1", description: "初めてゲームをクリアした" }
    ], session[:unlocked_trophies_data]

    with_clerk_session do
      follow_redirect!
    end

    assert_response :success
    assert_select '[data-controller="trophy-result"]'
    assert_select ".trophy-result-card", count: 2
    assert_select "img.trophy-result-icon[src*='trophies/levels/level_10']"
    assert_select "img.trophy-result-icon[src*='trophies/clears/clear_1']"
    assert_select "img.trophy-result-logo[alt='トロフィーを獲得！'][src*='trophies/trophy_get']"
    assert_select "button[data-trophy-result-target='closeButton'][hidden]"
    assert_nil session[:unlocked_trophies_data]
  end

  test "10本目のクリア済みゲーム登録後にトロフィー獲得モーダルを表示する" do
    8.times do |index|
      @user.games.create!(title: "Cleared game #{index}", status: Game::STATUS_BACKLOG)
    end
    @user.games.update_all(status: Game::STATUS_CLEARED)
    @user.unlock_trophies!

    with_clerk_session do
      post games_path, params: {
        game: { title: "Tenth cleared game", status: Game::STATUS_CLEARED }
      }
    end

    assert_redirected_to game_path(Game.order(:created_at).last)
    assert @user.user_trophies.joins(:trophy).exists?(trophies: { code: "clear_10" })
    assert_equal [
      { name: "十番勝負", code: "clear_10", description: "ゲームを10本クリアした" }
    ], session[:unlocked_trophies_data]

    with_clerk_session do
      follow_redirect!
    end

    assert_response :success
    assert_select '[data-controller="trophy-result"]'
    assert_select ".trophy-result-name", text: "十番勝負"
    assert_nil session[:unlocked_trophies_data]
  end

  test "クリア済みゲームのジャンル変更で5本目のRPGトロフィーモーダルを表示する" do
    Trophy.create!(code: "genre_rpg_5", name: "ロールプレイヤー", description: "RPGを5本クリアした証")
    4.times do |index|
      @user.games.create!(title: "RPG #{index}", genre: "RPG", status: Game::STATUS_BACKLOG)
    end
    @user.games.where(genre: "RPG").update_all(status: Game::STATUS_CLEARED)
    @game.update_columns(status: Game::STATUS_CLEARED)
    @user.unlock_trophies!(@game)

    with_clerk_session do
      patch game_path(@game), params: { game: { genre: "RPG" } }
    end

    assert_redirected_to game_path(@game)
    assert_equal [
      { name: "ロールプレイヤー", code: "genre_rpg_5", description: "RPGを5本クリアした証" }
    ], session[:unlocked_trophies_data]

    with_clerk_session do
      follow_redirect!
    end

    assert_response :success
    assert_select '[data-controller="trophy-result"]'
    assert_select ".trophy-result-name", text: "ロールプレイヤー"
  end

  test "IGDB画像添付の追加保存後も新規RPGトロフィーのモーダルデータを維持する" do
    Trophy.create!(code: "genre_rpg_5", name: "ロールプレイヤー", description: "RPGを5本クリアした証")
    4.times do |index|
      @user.games.create!(title: "RPG #{index}", genre: "RPG", status: Game::STATUS_BACKLOG)
    end
    @user.games.where(genre: "RPG").update_all(status: Game::STATUS_CLEARED)
    @user.unlock_trophies!(@game)

    fake_client = Object.new
    fake_client.define_singleton_method(:attach_cover_image) { |game, _url| game.save! }

    External::IgdbClient.stub(:new, fake_client) do
      with_clerk_session do
        post games_path, params: {
          game: { title: "Final Fantasy X", genre: "RPG", status: Game::STATUS_CLEARED },
          igdb_image_url: "https://images.igdb.com/cover.jpg"
        }
      end
    end

    assert_redirected_to game_path(Game.order(:created_at).last)
    assert_equal [
      { name: "ロールプレイヤー", code: "genre_rpg_5", description: "RPGを5本クリアした証" }
    ], session[:unlocked_trophies_data]

    with_clerk_session do
      follow_redirect!
    end

    assert_response :success
    assert_select '[data-controller="trophy-result"]'
    assert_select ".trophy-result-name", text: "ロールプレイヤー"
  end
end
