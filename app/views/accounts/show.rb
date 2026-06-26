# frozen_string_literal: true

class Views::Accounts::Show < Views::Base
  def initialize(account:)
    @account = account
  end

  def view_template
    render Views::Layouts::Sidebar::Account.new do
      div(class: "mb-6 flex items-center gap-4") do
        Heading(level: 1) { @account.name }
      end

      section(class: "mb-8") do
        Heading(level: 2, class: "mb-4") { "Members" }
        render Views::Accounts::MembersList.new(account: @account, current_user: current_user)
      end
    end
  end
end
