module Accounts
  class TransferOwnership
    Result = Data.define(:success, :account, :error) do
      def success? = success
    end

    def initialize(account:, new_owner:)
      @account   = account
      @new_owner = new_owner
    end

    def call
      membership = @account.account_users.find_by(user: @new_owner)

      return failure("That user is not a member of this account.") if membership.nil?
      return failure("That user is already the owner.") if membership.owner?

      @account.transaction do
        @account.account_users.where(owner: true).update_all(owner: false)
        membership.update!(owner: true, access_level: :full)
      end

      Result.new(success: true, account: @account, error: nil)
    end

    private

    def failure(message)
      Result.new(success: false, account: @account, error: message)
    end
  end
end
