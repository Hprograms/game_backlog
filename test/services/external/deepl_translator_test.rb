require "test_helper"

module External
  class DeeplTranslatorTest < ActiveSupport::TestCase
    SuccessResponse = Struct.new(:code, :body) do
      def is_a?(type)
        type == Net::HTTPSuccess || super
      end
    end

    setup do
      @translator = External::DeeplTranslator.new
    end

    test "英語の文章をDeepL APIで日本語に翻訳する" do
      with_deepl_key("deepl-key") do
        response = SuccessResponse.new("200", {
          translations: [ { text: "日本語のあらすじ。" } ]
        }.to_json)

        @translator.stub(:perform_http_request, ->(_uri, _request) { response }) do
          assert_equal "日本語のあらすじ。", @translator.translate_to_japanese_if_needed("An English summary.")
        end
      end
    end

    test "すでに日本語が含まれる文章や空文字は翻訳APIを呼ばずにそのまま返す" do
      called = false
      @translator.stub(:translate, ->(_text) { called = true; "翻訳結果" }) do
        assert_equal "すでに日本語のあらすじです。", @translator.translate_to_japanese_if_needed("すでに日本語のあらすじです。")
        assert_equal "", @translator.translate_to_japanese_if_needed("")
        assert_nil @translator.translate_to_japanese_if_needed(nil)
      end

      assert_not called
    end

    test "翻訳APIの通信に失敗した場合は元の文章をそのまま返す" do
      with_deepl_key("deepl-key") do
        failure = ->(_host, _port, **_options, &_block) { raise IOError, "connection failed" }

        Net::HTTP.stub(:start, failure) do
          assert_equal "Original summary", @translator.translate("Original summary")
        end
      end
    end

    private

    def with_deepl_key(api_key)
      previous_key = ENV["DEEPL_API_KEY"]
      ENV["DEEPL_API_KEY"] = api_key
      yield
    ensure
      if previous_key.nil?
        ENV.delete("DEEPL_API_KEY")
      else
        ENV["DEEPL_API_KEY"] = previous_key
      end
    end
  end
end
