# frozen_string_literal: true

class Views::Accounts::MembersList < Views::Base
  def initialize(account:, current_user:)
    @account = account
    @current_user = current_user
  end

  def view_template
    viewer_is_owner = @account.owned_by?(@current_user)

    div(id: "account-members") do
      Table do
        TableHeader do
          TableRow do
            TableHead { "Name" }
            TableHead { "Role" }
            TableHead { "Actions" }
          end
        end
        TableBody do
          @account.account_users.includes(:user).each do |account_user|
            render Views::Accounts::MemberRow.new(
              account: @account,
              account_user: account_user,
              viewer_is_owner: viewer_is_owner
            )
          end
        end
      end
    end
  end
end
