module Users
  # Clerkの認証ユーザー情報から、アプリ内のUserレコードを検索または作成して同期するサービス
  class ClerkSynchronizer
    # Clerkユーザーに対応するアプリ内Userを返す（未登録ならメール紐づけまたは新規作成する）
    def call(clerk_user)
      clerk_user_id = extract_clerk_user_id(clerk_user)
      if clerk_user_id.blank?
        raise ArgumentError, "Clerk user must have an ID"
      end

      existing_user = User.find_by(clerk_user_id: clerk_user_id)
      if existing_user.present?
        return existing_user
      end

      email = extract_primary_email(clerk_user)
      if email.blank?
        raise ArgumentError, "Clerk user must have a primary email address"
      end

      find_or_create_within_transaction(clerk_user_id: clerk_user_id, email: email)
    rescue ActiveRecord::RecordNotUnique
      # 同時アクセスでユニーク制約違反が起きた場合は再検索し、それでも見つからなければ競合エラーとする
      recovered_user = User.find_by(clerk_user_id: clerk_user_id)
      if recovered_user.present?
        return recovered_user
      end

      raise User::ClerkIdentityConflict, "Clerk identity conflicts with an existing application user"
    end

    private

    # ClerkユーザーオブジェクトからIDを取り出す
    def extract_clerk_user_id(clerk_user)
      if clerk_user.nil?
        return nil
      end

      clerk_user.id
    end

    # Clerkユーザーのメールアドレス一覧から、プライマリ設定のメールアドレスを正規化して取り出す
    def extract_primary_email(clerk_user)
      primary_email_record = Array(clerk_user.email_addresses).find do |email_address|
        email_address.id == clerk_user.primary_email_address_id
      end

      if primary_email_record.nil?
        return nil
      end

      raw_email = primary_email_record.email_address
      if raw_email.blank?
        return nil
      end

      raw_email.strip.downcase
    end

    # トランザクション内で既存ユーザーへの紐づけ、または新規作成を行う
    def find_or_create_within_transaction(clerk_user_id:, email:)
      User.transaction do
        existing_user = User.find_by(clerk_user_id: clerk_user_id)
        if existing_user.present?
          next existing_user
        end

        user_by_email = User.find_by(email: email)
        if user_by_email.present?
          user_by_email.update!(clerk_user_id: clerk_user_id)
          next user_by_email
        end

        User.create!(
          clerk_user_id: clerk_user_id,
          email: email
        )
      end
    end
  end
end
