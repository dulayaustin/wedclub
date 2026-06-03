# frozen_string_literal: true

class Views::Accounts::Row < Views::Base
  def initialize(account:, current_account:)
    @account = account
    @current_account = current_account
  end

  def view_template
    active = @current_account&.id == @account.id
    TableRow(id: "account-row-#{@account.id}", class: active ? "bg-muted/50" : nil) do
      TableCell do
        div(class: "flex items-center gap-2") do
          plain @account.name
          Badge(variant: :outline) { "Selected" } if active
        end
      end
      TableCell { @account.created_at.strftime("%b %d, %Y") }
      TableCell do
        div(class: "flex items-center gap-2") do
          unless active
            Form(action: account_session_path, method: :post) do
              input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
              input(type: :hidden, name: "account_id", value: @account.id)
              Button(type: :submit, variant: :outline, size: :sm) { "Select" }
            end
          end

          Sheet do
            SheetTrigger do
              Button(variant: :ghost, size: :sm) { "Edit" }
            end
            SheetContent(side: :right, class: "sm:max-w-lg") do
              SheetHeader do
                SheetTitle { "Edit Account" }
              end
              SheetMiddle do
                render Views::Accounts::Form.new(
                  account: @account,
                  sheet_mode: true,
                  form_id: "account-edit-form-#{@account.id}"
                )
              end
            end
          end
        end
      end
    end
  end
end
