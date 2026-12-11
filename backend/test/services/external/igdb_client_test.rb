require "test_helper"

module External
  class IgdbClientTest < ActiveSupport::TestCase
    # Net::HTTPSuccess として振る舞うテスト用レスポンス
    SuccessResponse = Struct.new(:code, :body) do
      def is_a?(type)
        type == Net::HTTPSuccess || super
      end
    end

    # 失敗レスポンスを表すテスト用レスポンス
    ErrorResponse = Struct.new(:code, :body)

    setup do
      @client = External::IgdbClient.new
    end

    test "IGDB検索であらすじを翻訳せずに整形して取得する" do
      with_env("IGDB_CLIENT_ID" => "client-id", "DEEPL_API_KEY" => "deepl-key") do
        response = SuccessResponse.new("200", [ {
          name: "Example Game",
          cover: { url: "//images.igdb.com/igdb/image/upload/t_thumb/co123.jpg" },
          platforms: [ { name: "Nintendo Switch" } ],
          genres: [ { name: "Role-playing (RPG)" } ],
          involved_companies: [ { company: { name: "Example Studio" } } ],
          storyline: "An English storyline.",
          total_rating: 89.6
        } ].to_json)
        requests = []

        @client.stub(:fetch_access_token, "bearer-token") do
          @client.stub(:perform_http_request, ->(_uri, request) {
            requests << request
            response
          }) do
            @results = @client.search("Example Game")
          end
        end

        result = @results.fetch(0)
        assert_equal "Example Game", result[:name]
        assert_equal "https://images.igdb.com/igdb/image/upload/t_cover_big/co123.jpg", result[:image]
        assert_equal [ "Switch" ], result[:platforms]
        assert_equal [ "RPG" ], result[:genres]
        assert_equal 90, result[:igdb_rating]
        assert_equal "Example Studio", result[:developer]
        assert_equal "An English storyline.", result[:description]
        assert_equal "Bearer bearer-token", requests.first["Authorization"]
        assert_includes requests.first.body, 'search "Example Game";'
        assert_includes requests.first.body, "storyline"
        assert_includes requests.first.body, "involved_companies.company.name"
        assert_equal 1, requests.length
      end
    end

    test "ノイズカテゴリを除外しつつ拡張版とリメイクを保持する" do
      with_env("IGDB_CLIENT_ID" => "client-id") do
        games = [
          { name: "Small DLC", category: 1 },
          { name: "Bundle", category: 3 },
          { name: "Pack", category: 13 },
          { name: "Base Game", category: 0 },
          { name: "Large Expansion", category: 2 },
          { name: "Standalone Expansion", category: 4 },
          { name: "Remake", category: 8 },
          { name: "Remaster", category: 9 },
          { name: "Expanded Game", category: 10 },
          { name: "Port", category: 11 }
        ]
        responses = [
          SuccessResponse.new("200", games.to_json),
          SuccessResponse.new("200", [
            { name: "Expanded Game", category: 10 },
            { name: "Port", category: 11 }
          ].to_json)
        ]

        @client.stub(:fetch_access_token, "token") do
          @client.stub(:perform_http_request, ->(*) { responses.shift }) do
            @results = @client.search("Example Game")
            @retained_later_categories = @client.search("Example Game 2").map { |game| game[:name] }
          end
        end

        assert_equal [
          "Base Game",
          "Large Expansion",
          "Standalone Expansion",
          "Remake",
          "Remaster"
        ], @results.map { |game| game[:name] }
        assert_equal [ "Expanded Game", "Port" ], @retained_later_categories
      end
    end

    test "あらすじがない場合や空文字の場合はフォールバックの説明文を使う" do
      fallback = External::IgdbClient::DEFAULT_DESCRIPTION

      [ nil, "" ].each do |storyline|
        result = @client.send(:format_game, { "name" => "Example Game", "storyline" => storyline })
        assert_equal fallback, result[:description]
      end
    end

    test "アクセストークンはRailsキャッシュから再利用される" do
      with_env("IGDB_CLIENT_ID" => "client-id", "IGDB_CLIENT_SECRET" => "client-secret") do
        request_count = 0
        cache_entries = {}
        cache_expirations = []
        cache = Object.new
        cache.define_singleton_method(:read) { |key| cache_entries[key] }
        cache.define_singleton_method(:write) do |key, value, expires_in:|
          cache_entries[key] = value
          cache_expirations << expires_in
        end

        http = Object.new
        http.define_singleton_method(:request) do |_request|
          request_count += 1
          SuccessResponse.new("200", { access_token: "cached-token", expires_in: 3600 }.to_json)
        end

        Rails.stub(:cache, cache) do
          Net::HTTP.stub(:start, ->(_host, _port, **_options, &block) { block.call(http) }) do
            assert_equal "cached-token", @client.send(:fetch_access_token)
            assert_equal "cached-token", @client.send(:fetch_access_token)
          end
        end

        assert_equal 1, request_count
        assert_in_delta 3540, cache_expirations.fetch(0).to_f, 1
      end
    end

    test "ゲーム検索結果は正規化されたキーでキャッシュされ、2回目以降はAPIを叩かない" do
      with_env("IGDB_CLIENT_ID" => "client-id") do
        memory_cache = ActiveSupport::Cache::MemoryStore.new
        request_count = 0
        response = SuccessResponse.new("200", [ {
          name: "Dragon Quest XI",
          cover: { url: "//images.igdb.com/igdb/image/upload/t_thumb/co123.jpg" },
          platforms: [ { name: "Nintendo Switch" } ],
          genres: [ { name: "Role-playing (RPG)" } ],
          involved_companies: [ { company: { name: "Square Enix" } } ],
          storyline: "An RPG adventure.",
          total_rating: 91.2
        } ].to_json)

        Rails.stub(:cache, memory_cache) do
          @client.stub(:fetch_access_token, "bearer-token") do
            @client.stub(:perform_http_request, ->(_uri, _request) {
              request_count += 1
              response
            }) do
              first_results = @client.search("Dragon Quest XI")
              second_results = @client.search("  dragon quest xi  ")

              assert_equal first_results, second_results
              assert_equal "Dragon Quest XI", second_results.first[:name]
              assert_equal 1, request_count
              assert memory_cache.exist?("igdb_game_search_v1:dragon quest xi")
            end
          end
        end
      end
    end

    test "APIがエラーレスポンスを返した場合は空配列をキャッシュしない" do
      with_env("IGDB_CLIENT_ID" => "client-id") do
        memory_cache = ActiveSupport::Cache::MemoryStore.new
        error_response = ErrorResponse.new("503", "Service Unavailable")

        Rails.stub(:cache, memory_cache) do
          @client.stub(:fetch_access_token, "bearer-token") do
            @client.stub(:perform_http_request, ->(_uri, _request) { error_response }) do
              results = @client.search("Error Game")
              assert_equal [], results
              assert_not memory_cache.exist?("igdb_game_search_v1:error game")
            end
          end
        end
      end
    end

    private

    # テスト中だけ環境変数を一時的に差し替え、終了後に元の状態へ戻す
    def with_env(overrides)
      previous_values = {}
      overrides.each_key do |key|
        previous_values[key] = ENV[key]
      end

      overrides.each do |key, value|
        ENV[key] = value
      end

      yield
    ensure
      previous_values.each do |key, value|
        if value.nil?
          ENV.delete(key)
        else
          ENV[key] = value
        end
      end
    end
  end
end
