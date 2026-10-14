# frozen_string_literal: true

module Accounts
  class AcceptCollaboratorInvite
    Result = Data.define(:success, :account, :error) do
      def success? = success
    end

    def initialize(invite:, user:)
      @invite = invite
      @user   = user
    end

    def call
      return failure("This invite is no longer valid.") unless @invite.pending?

      account = @invite.account

      account.transaction do
        unless account.account_users.exists?(user: @user)
          account.account_users.create!(user: @user, role: @invite.role, access_level: @invite.access_level)
        end
        @invite.update!(accepted_at: Time.current, accepted_by: @user)
      end

      Result.new(success: true, account: account, error: nil)
    end

    private

    def failure(message)
      Result.new(success: false, account: @invite.account, error: message)
    end
  end
end
