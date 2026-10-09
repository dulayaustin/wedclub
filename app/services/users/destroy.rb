# frozen_string_literal: true

module Users
  class Destroy
    CONFIRMATION_PHRASE = "DELETE"

    Result = Data.define(:success, :user, :errors) do
      def success? = success
    end

    def initialize(user:, password:, confirmation:)
      @user         = user
      @password     = password.to_s
      @confirmation = confirmation.to_s.strip
    end

    def call
      return failure(password: "Incorrect password.") unless @user.valid_password?(@password)
      return failure(confirmation: %(Type "#{CONFIRMATION_PHRASE}" to confirm.)) unless @confirmation == CONFIRMATION_PHRASE

      shared_account_names = @user.shared_owned_accounts.pluck(:name)
      if shared_account_names.any?
        return failure(base: "Transfer ownership of #{shared_account_names.to_sentence} before deleting your account.")
      end

      ActiveRecord::Base.transaction do
        @user.owned_accounts.to_a.each(&:destroy!)
        @user.destroy!
      end

      UserMailer.with(email: @user.email, first_name: @user.first_name).account_deleted.deliver_later
      Result.new(success: true, user: @user, errors: {})
    end

    private

    def failure(errors)
      Result.new(success: false, user: @user, errors: errors)
    end
  end
end
