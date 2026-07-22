# frozen_string_literal: true

class Views::Accounts::Show < Views::Base
  def initialize(account:)
    @account = account
  end

  def view_template
    render Views::Layouts::Sidebar::Account.new do
      render Views::Accounts::ShowContent.new(account: @account, current_user: current_user)
    end
  end
end
