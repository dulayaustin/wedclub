# frozen_string_literal: true

class Views::Accounts::Index < Views::Base
  def initialize(accounts:)
    @accounts = accounts
  end

  def view_template
    render Views::Layouts::Sidebar::Account.new do
      div(class: "flex items-center justify-between mb-6") do
        Heading(level: 1) { "Accounts" }
      end

      Table do
        TableHeader(class: "hidden md:table-header-group") do
          TableRow do
            TableHead { "Name" }
            TableHead { "Created" }
            TableHead(class: "w-px") do
              span(class: "sr-only") { "Actions" }
            end
          end
        end
        TableBody(id: "accounts-table-body") do
          if @accounts.any?
            @accounts.each do |account|
              render Views::Accounts::Row.new(account: account, current_account: current_account)
            end
          else
            render Views::Accounts::EmptyRow.new
          end
        end
      end
    end
  end
end
