require "net/http"
require "json"

module External
  # DeepL APIを使って英語などのゲームあらすじを日本語へ翻訳するクライアント
  class DeeplTranslator
    API_ENDPOINT = "https://api-free.deepl.com/v2/translate".freeze
    TARGET_LANGUAGE = "JA".freeze
    OPEN_TIMEOUT_SECONDS = 5
    READ_TIMEOUT_SECONDS = 10

    # 日本語（ひらがな・カタカナ・漢字）のいずれかが含まれているかを判定する正規表現
    JAPANESE_CHARACTER_PATTERN = /[\p{Hiragana}\p{Katakana}\p{Han}]/

    # すでに日本語が含まれている文章は翻訳せず、外国語の文章だけを日本語へ翻訳して返す
    def translate_to_japanese_if_needed(text)
      if text.blank?
        return text
      end

      if japanese_text?(text)
        return text
      end

      translated_text = translate(text)
      if translated_text.present?
        translated_text
      else
        text
      end
    end

    # 指定された文章をDeepL APIで日本語に翻訳する（失敗時は元の文章をそのまま返す）
    def translate(text)
      api_key = ENV["DEEPL_API_KEY"]
      if text.blank? || api_key.blank?
        return text
      end

      uri = URI(API_ENDPOINT)
      request = build_translate_request(uri, api_key, text)
      response = perform_http_request(uri, request)

      unless response.is_a?(Net::HTTPSuccess)
        Rails.logger.error("DeepL API Error [#{response.code}]: #{response.body}")
        return text
      end

      parsed_body = JSON.parse(response.body)
      translated_text = extract_translated_text(parsed_body)

      if translated_text.present?
        translated_text
      else
        text
      end
    rescue StandardError => error
      Rails.logger.error("DeepL API Error: #{error.message}")
      text
    end

    private

    # 文章に日本語文字が含まれているかを判定する
    def japanese_text?(text)
      text.match?(JAPANESE_CHARACTER_PATTERN)
    end

    # DeepL APIへ送信するPOSTリクエストを組み立てる
    def build_translate_request(uri, api_key, text)
      request = Net::HTTP::Post.new(uri)
      request["Authorization"] = "DeepL-Auth-Key #{api_key}"
      request["Content-Type"] = "application/x-www-form-urlencoded"
      request.set_form_data(text: text, target_lang: TARGET_LANGUAGE)
      request
    end

    # HTTP通信を実行する（タイムアウトを設定して長時間ハングを防ぐ）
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

    # DeepLのレスポンスJSONから翻訳済み文字列を取り出す
    def extract_translated_text(parsed_body)
      if parsed_body.nil?
        return nil
      end

      translations = parsed_body["translations"]
      if translations.blank?
        return nil
      end

      first_translation = translations[0]
      if first_translation.nil?
        return nil
      end

      first_translation["text"]
    end
  end
end
