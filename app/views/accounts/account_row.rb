# frozen_string_literal: true

class Views::Accounts::AccountRow < Views::Base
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

          AlertDialog do
            AlertDialogTrigger do
              Button(variant: :ghost, size: :sm) { "Delete" }
            end
            AlertDialogContent do
              AlertDialogHeader do
                AlertDialogTitle { "Delete account?" }
                AlertDialogDescription { "This will permanently delete \"#{@account.name}\". This action cannot be undone." }
              end
              AlertDialogFooter do
                AlertDialogCancel(size: :sm) { "Cancel" }
                Form(action: account_path(@account), method: :post,
                     data: { action: "turbo:submit-end->ruby-ui--alert-dialog#dismiss" }) do
                  input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
                  input(type: :hidden, name: "_method", value: "delete")
                  Button(type: :submit, variant: :destructive, size: :sm) { "Delete" }
                end
              end
            end
          end
        end
      end
    end
  end
end
