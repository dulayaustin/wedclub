# frozen_string_literal: true

class Views::Accounts::Index < Views::Base
  def initialize(accounts:)
    @accounts = accounts
  end

  def view_template
    render Views::Layouts::Sidebar::Account.new do
      div(class: "flex items-center justify-between mb-6") do
        Heading(level: 1) { "Accounts" }

        Sheet do
          SheetTrigger do
            Button(variant: :primary) { "New Account" }
          end
          SheetContent(side: :right, class: "sm:max-w-lg") do
            SheetHeader do
              SheetTitle { "New Account" }
            end
            SheetMiddle do
              render Views::Accounts::Form.new(
                account: Account.new,
                sheet_mode: true,
                form_id: "account-add-form"
              )
            end
          end
        end
      end

      Table do
        TableHeader do
          TableRow do
            TableHead { "Name" }
            TableHead { "Created" }
            TableHead { "Actions" }
          end
        end
        TableBody(id: "accounts-table-body") do
          if @accounts.any?
            @accounts.each do |account|
              render Views::Accounts::AccountRow.new(account: account, current_account: current_account)
            end
          else
            render Views::Accounts::EmptyRow.new
          end
        end
      end
    end
  end
end
