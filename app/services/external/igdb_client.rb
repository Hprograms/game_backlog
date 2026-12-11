require "net/http"
require "json"
require "stringio"

module External
  # IGDB API（および認証用のTwitch OAuth）と通信してゲーム情報の検索と画像取得を行うクライアント
  class IgdbClient
    IGDB_GAMES_ENDPOINT = "https://api.igdb.com/v4/games".freeze
    TWITCH_TOKEN_ENDPOINT = "https://id.twitch.tv/oauth2/token".freeze
    ALLOWED_IMAGE_HOST = "images.igdb.com".freeze

    TOKEN_CACHE_KEY = "igdb_api_access_token_v2".freeze
    TOKEN_CACHE_TTL = 50.days
    TOKEN_EXPIRY_BUFFER_SECONDS = 60
    SEARCH_CACHE_KEY_PREFIX = "igdb_game_search_v1".freeze
    SEARCH_CACHE_TTL = 24.hours

    MAX_SEARCH_RESULTS = 5
    API_FETCH_LIMIT = 15
    MAX_COVER_IMAGE_BYTES = 15.megabytes
    OPEN_TIMEOUT_SECONDS = 5
    READ_TIMEOUT_SECONDS = 10

    DEFAULT_DESCRIPTION = "ストーリーの詳細は不明だ。君自身の目で確かめよう。".freeze
    DEFAULT_COVER_FILENAME = "igdb-game-cover.jpg".freeze

    # IGDBのカテゴリID（DLCやバンドル等のノイズを除外し、遊べる本編系のみ残す）
    SEARCHABLE_GAME_CATEGORIES = {
      main_game: 0,            # 本編
      expansion: 2,            # 大型拡張コンテンツ
      standalone_expansion: 4, # 単体起動できる拡張版
      remake: 8,               # リメイク
      remaster: 9,             # リマスター
      expanded_game: 10,       # 要素追加版（完全版など）
      port: 11                 # 他機種への移植版
    }.freeze
    SEARCHABLE_GAME_CATEGORY_IDS = SEARCHABLE_GAME_CATEGORIES.values.freeze

    # IGDBのプラットフォーム名をアプリ内の表記に揃える対応表
    PLATFORM_NAME_MAP = {
      "Nintendo Switch" => "Switch",
      "PlayStation 5" => "PS5",
      "PlayStation 4" => "PS4",
      "Xbox One" => "Xbox",
      "Xbox Series X|S" => "Xbox",
      "PC (Microsoft Windows)" => "PC"
    }.freeze

    # IGDBのジャンル名をアプリ内の表記に揃える対応表
    GENRE_NAME_MAP = {
      "Action" => "アクション",
      "Adventure" => "アドベンチャー",
      "Role-playing (RPG)" => "RPG",
      "RPG" => "RPG",
      "Simulator" => "シミュレーション",
      "Sport" => "スポーツ"
    }.freeze

    # タイトル文字列でIGDBのゲーム候補を検索する（成功時のみキャッシュに保存する）
    def search(query)
      normalized_query = query.to_s.strip.downcase
      if normalized_query.blank?
        return []
      end

      client_id = ENV["IGDB_CLIENT_ID"]
      token = fetch_access_token
      if client_id.blank? || token.blank?
        return []
      end

      cache_key = "#{SEARCH_CACHE_KEY_PREFIX}:#{normalized_query}"
      cached_games = Rails.cache.read(cache_key)
      unless cached_games.nil?
        return cached_games
      end

      raw_games = request_games_from_igdb(query.to_s.strip, client_id, token)
      if raw_games.nil?
        # 通信エラーや異常レスポンス時は空配列をキャッシュせず、次回再試行できるようにする
        return []
      end

      formatted_games = filter_and_format_games(raw_games)
      Rails.cache.write(cache_key, formatted_games, expires_in: SEARCH_CACHE_TTL)
      formatted_games
    rescue StandardError => error
      Rails.logger.error("IGDB API Error: #{error.message}")
      []
    end

    # IGDBのパッケージ画像URLから画像をダウンロードし、GameレコードのActive Storageに添付する
    def attach_cover_image(game, image_url)
      if image_url.blank?
        return
      end

      uri = URI.parse(image_url)
      unless valid_igdb_image_uri?(uri)
        return
      end

      response = perform_http_request(uri, Net::HTTP::Get.new(uri))
      unless response.is_a?(Net::HTTPSuccess)
        return
      end

      content_type = response["content-type"].to_s.split(";").first.to_s
      unless valid_image_response?(content_type, response.body)
        return
      end

      filename = File.basename(uri.path)
      if filename.blank?
        filename = DEFAULT_COVER_FILENAME
      end

      game.image.attach(
        io: StringIO.new(response.body),
        filename: filename,
        content_type: content_type
      )
    rescue StandardError => error
      Rails.logger.error("IGDB cover image error: #{error.message}")
    end

    private

    # Twitch OAuthで取得したアクセストークンをキャッシュから取得（未取得なら新規発行）する
    def fetch_access_token
      credentials = igdb_credentials
      if credentials.nil?
        return nil
      end

      token_data = Rails.cache.read(TOKEN_CACHE_KEY)
      if token_data.nil?
        token_data = request_access_token(credentials[:client_id], credentials[:client_secret])
        if token_data.nil?
          return nil
        end

        remaining_seconds = token_data[:expires_at] - Time.current
        ttl = [ remaining_seconds, TOKEN_CACHE_TTL ].min
        Rails.cache.write(TOKEN_CACHE_KEY, token_data, expires_in: ttl)
      end

      token_data[:access_token]
    rescue StandardError => error
      Rails.logger.error("Twitch OAuth Error: #{error.message}")
      nil
    end

    # IGDB APIへ検索クエリを送信し、生データの配列を返す
    def request_games_from_igdb(raw_query, client_id, token)
      uri = URI(IGDB_GAMES_ENDPOINT)
      request = Net::HTTP::Post.new(uri)
      request["Client-ID"] = client_id
      request["Authorization"] = "Bearer #{token}"
      request["Content-Type"] = "text/plain"
      request.body = build_apicalypse_query(raw_query)

      perform_json_request(uri, request)
    end

    # IGDB独自の検索言語（Apicalypse）のクエリ文字列を作成する
    # version_parent = null を指定することで、限定版・デラックス版などの派生エディション重複を防ぐ
    def build_apicalypse_query(query)
      escaped_query = query.to_s.gsub(/[\\"]/) { |character| "\\#{character}" }
      category_list = SEARCHABLE_GAME_CATEGORY_IDS.join(",")

      <<~QUERY.squish
        search "#{escaped_query}";
        fields name, cover.url, platforms.name, genres.name, involved_companies.company.name, storyline, total_rating, game_type.*;
        where game_type = (#{category_list}) & version_parent = null;
        limit #{API_FETCH_LIMIT};
      QUERY
    end

    # 検索結果から対象カテゴリのみを抽出し、上位5件をアプリ用ハッシュに整形する
    def filter_and_format_games(raw_games)
      filtered_games = raw_games.select do |game|
        category_id = extract_category_id(game)
        category_id.nil? || SEARCHABLE_GAME_CATEGORY_IDS.include?(category_id)
      end

      filtered_games.first(MAX_SEARCH_RESULTS).map do |game|
        format_game(game)
      end
    end

    # IGDBのバージョン差異（category / game_type.id）を吸収してカテゴリIDを取得する
    def extract_category_id(game)
      if game["category"].present?
        return game["category"]
      end

      game.dig("game_type", "id")
    end

    # IGDBのゲームJSONをアプリのサジェスト表示・登録フォーム用ハッシュに変換する
    def format_game(game)
      {
        name: game["name"],
        image: build_cover_image_url(game),
        platforms: extract_mapped_names(game["platforms"], PLATFORM_NAME_MAP),
        genres: extract_mapped_names(game["genres"], GENRE_NAME_MAP),
        igdb_rating: extract_rounded_rating(game["total_rating"]),
        developer: extract_first_developer(game["involved_companies"]),
        description: extract_description(game["storyline"])
      }
    end

    # サムネイルURL（//images.igdb.com/.../t_thumb/...）をHTTPSの高画質URLへ変換する
    def build_cover_image_url(game)
      raw_url = game.dig("cover", "url")
      if raw_url.blank?
        return nil
      end

      https_url = raw_url.sub(%r{\A//}, "https://")
      https_url.sub("t_thumb", "t_cover_big")
    end

    # プラットフォームやジャンルの配列から、アプリ対応済みの名称だけを重複なしで取り出す
    def extract_mapped_names(entries, name_map)
      results = []
      Array(entries).each do |entry|
        mapped_name = name_map[entry["name"]]
        if mapped_name.present?
          results << mapped_name
        end
      end
      results.uniq
    end

    # 評価スコアがあれば整数に丸めて返す
    def extract_rounded_rating(total_rating)
      if total_rating.nil?
        return nil
      end

      total_rating.round
    end

    # 関連会社一覧から先頭の会社名を開発元として取得する
    def extract_first_developer(involved_companies)
      Array(involved_companies).each do |entry|
        company_name = entry.dig("company", "name")
        if company_name.present?
          return company_name
        end
      end
      nil
    end

    # あらすじが空の場合はデフォルトの案内文を返す
    def extract_description(storyline)
      if storyline.present?
        storyline
      else
        DEFAULT_DESCRIPTION
      end
    end

    # Twitch OAuthエンドポイントからクライアント認証トークンを新規取得する
    def request_access_token(client_id, client_secret)
      uri = URI(TWITCH_TOKEN_ENDPOINT)
      request = Net::HTTP::Post.new(uri)
      request.set_form_data(
        grant_type: "client_credentials",
        client_id: client_id,
        client_secret: client_secret
      )

      body = perform_json_request(uri, request)
      if body.nil?
        return nil
      end

      expires_in = body.fetch("expires_in").to_i
      safe_expires_in = [ expires_in - TOKEN_EXPIRY_BUFFER_SECONDS, 1 ].max
      {
        access_token: body.fetch("access_token"),
        expires_at: Time.current + safe_expires_in.seconds
      }
    end

    # JSONレスポンスを期待するHTTP通信を実行し、成功時のみパース結果を返す
    def perform_json_request(uri, request)
      response = perform_http_request(uri, request)
      if response.is_a?(Net::HTTPSuccess)
        return JSON.parse(response.body)
      end

      Rails.logger.error("External API Error [#{response.code}]: #{response.body}")
      nil
    end

    # タイムアウト付きでHTTPリクエストを実行する
    def perform_http_request(uri, request)
      use_ssl = (uri.scheme == "https")
      Net::HTTP.start(
        uri.host,
        uri.port,
        use_ssl: use_ssl,
        open_timeout: OPEN_TIMEOUT_SECONDS,
        read_timeout: READ_TIMEOUT_SECONDS
      ) do |http|
        http.request(request)
      end
    end

    # SSRF対策として、画像取得先がHTTPSのIGDB公式画像ホストであることを検証する
    def valid_igdb_image_uri?(uri)
      uri.is_a?(URI::HTTPS) && uri.host == ALLOWED_IMAGE_HOST
    end

    # ダウンロード結果が画像であり、サイズ上限以内であることを検証する
    def valid_image_response?(content_type, body)
      content_type.start_with?("image/") && body.bytesize <= MAX_COVER_IMAGE_BYTES
    end

    # 環境変数からIGDBの認証情報を取得する
    def igdb_credentials
      client_id = ENV["IGDB_CLIENT_ID"]
      client_secret = ENV["IGDB_CLIENT_SECRET"]
      if client_id.blank? || client_secret.blank?
        return nil
      end

      { client_id: client_id, client_secret: client_secret }
    end
  end
end
