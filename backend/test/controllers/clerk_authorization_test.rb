require "test_helper"

# Clerk認証とユーザー単位の認可（他人のゲーム操作拒否）をJSON API経由で検証するテスト
class ClerkAuthorizationTest < ActionDispatch::IntegrationTest
  setup do
    @clerk_user = build_clerk_user("user_clerk_owner", "owner@example.com")
    @user = User.create!(
      email: "owner@example.com",
      clerk_user_id: @clerk_user.id,
      name: "オーナー"
    )
    @game = Game.create!(title: "Owner game", status: Game::STATUS_BACKLOG, user: @user)
  end

  test "未認証のAPIリクエストは401を返す" do
    get api_v1_games_path, as: :json
    assert_response :unauthorized

    get search_api_v1_games_path, params: { query: "game" }, as: :json
    assert_response :unauthorized
  end

  test "Clerkセッションがあればアプリ内ユーザーのゲーム一覧を返す" do
    with_clerk_session(@clerk_user) do
      get api_v1_games_path, as: :json
    end

    assert_response :success
    titles = response.parsed_body["games"].map { |game| game["title"] }
    assert_includes titles, "Owner game"
  end

  test "別のClerkユーザーは他人のゲームを参照・更新・削除・タイマー記録できない" do
    attacker = build_clerk_user("user_clerk_attacker", "attacker@example.com")
    User.create!(
      email: "attacker@example.com",
      clerk_user_id: attacker.id,
      name: "侵入者"
    )

    with_clerk_session(attacker) do
      get api_v1_game_path(@game), as: :json
    end
    assert_response :not_found

    with_clerk_session(attacker) do
      patch api_v1_game_path(@game), params: { game: { title: "Changed by attacker" } }, as: :json
    end
    assert_response :not_found
    assert_equal "Owner game", @game.reload.title

    with_clerk_session(attacker) do
      delete api_v1_game_path(@game), as: :json
    end
    assert_response :not_found
    assert Game.exists?(@game.id)

    with_clerk_session(attacker) do
      post timer_update_api_v1_game_path(@game), params: { play_time_minutes: 10 }, as: :json
    end
    assert_response :not_found
    assert_nil @game.reload.play_time
  end

  test "ゲーム作成時の所有者はClerkセッションのアプリ内ユーザーになる" do
    assert_difference("Game.count", 1) do
      with_clerk_session(@clerk_user) do
        post api_v1_games_path,
          params: { game: { title: "New owner game", status: Game::STATUS_BACKLOG } },
          as: :json
      end
    end

    assert_response :created
    assert_equal @user, Game.find_by!(title: "New owner game").user
  end
end
