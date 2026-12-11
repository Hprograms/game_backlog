require "test_helper"

module Api
  module V1
    # /api/v1/me・profile・trophies・activities のJSON APIを検証するテスト
    class AccountAndCollectionApiTest < ActionDispatch::IntegrationTest
      self.fixture_table_names = []

      setup do
        @clerk_user = build_clerk_user("user_clerk_api_account", "api-account@example.com")
        @user = User.create!(
          email: "api-account@example.com",
          clerk_user_id: @clerk_user.id,
          name: "初期勇者",
          level: 2,
          exp: 151
        )
        @game = Game.create!(user: @user, title: "テストゲーム", status: Game::STATUS_BACKLOG)
      end

      test "GET /api/v1/me でユーザー情報とレベル進捗を返す" do
        with_clerk_session do
          get api_v1_me_path, as: :json
        end

        assert_response :success
        user_data = response.parsed_body["user"]
        assert_equal "初期勇者", user_data["name"]
        assert_equal 2, user_data["level"]
        assert_equal 39, user_data["level_progress"]["percentage"]
      end

      test "PATCH /api/v1/profile で勇者名を更新でき、16文字以上は422を返す" do
        with_clerk_session do
          patch api_v1_profile_path, params: { user: { name: "新しい勇者" } }, as: :json
        end

        assert_response :success
        assert_equal "新しい勇者", @user.reload.name

        with_clerk_session do
          patch api_v1_profile_path, params: { user: { name: "あ" * 16 } }, as: :json
        end

        assert_response :unprocessable_entity
        assert_not_empty response.parsed_body["errors"]
      end

      test "GET /api/v1/trophies でカテゴリ別トロフィー一覧を返す" do
        trophy = Trophy.create!(code: "level_10", name: "冒険の始まり", description: "レベル10達成")
        @user.user_trophies.create!(trophy: trophy, unlocked_at: Time.current)

        with_clerk_session do
          get api_v1_trophies_path, as: :json
        end

        assert_response :success
        categories = response.parsed_body["categories"]
        assert_equal 1, categories.size
        assert_equal "レベル到達", categories.first["title"]
        assert_equal true, categories.first["trophies"].first["unlocked"]
        assert_equal "/images/trophies/levels/level_10.png", categories.first["trophies"].first["image_path"]
      end

      test "GET /api/v1/activities で冒険の書を20件ずつページングして返す" do
        21.times do |index|
          Activity.create!(
            user: @user,
            game: @game,
            action_type: Activity::ACTION_STARTED,
            occurred_at: index.minutes.ago
          )
        end

        with_clerk_session do
          get api_v1_activities_path, as: :json
        end

        assert_response :success
        body = response.parsed_body
        assert_equal 20, body["activities"].size
        assert_equal 2, body["next_page"]
      end
    end
  end
end
