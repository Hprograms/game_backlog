require "minitest/mock"

# Clerk認証をテストで再現するための共通ヘルパー
# 各コントローラーテストに重複していたスタブ処理を1箇所に集約する
module ClerkTestHelper
  # テスト用の疑似Clerkユーザーオブジェクトを生成する
  def build_clerk_user(id, email)
    email_address_id = "email_#{id}"
    email_record = Struct.new(:id, :email_address).new(email_address_id, email)

    Struct.new(:id, :primary_email_address_id, :email_addresses).new(
      id,
      email_address_id,
      [ email_record ]
    )
  end

  # 指定したClerkユーザーでログイン中のセッション状態を模擬してブロックを実行する
  def with_clerk_session(clerk_user = @clerk_user)
    proxy = Struct.new(:user?, :user).new(true, clerk_user)
    resolver = Object.new
    resolver.define_singleton_method(:resolve) do |env|
      env["clerk"] = proxy
      [ nil, {}, [] ]
    end

    Clerk::AuthenticateRequest.stub(:new, ->(_context) { resolver }) do
      yield
    end
  end
end
