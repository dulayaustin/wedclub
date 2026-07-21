# frozen_string_literal: true

class Views::Accounts::MemberRow < Views::Base
  def initialize(account:, account_user:, viewer_is_owner:)
    @account = account
    @account_user = account_user
    @viewer_is_owner = viewer_is_owner
  end

  def view_template
    user = @account_user.user
    TableRow do
      TableCell do
        div(class: "flex items-center gap-2") do
          plain user.full_name
          Badge(variant: :success) { "Owner" } if @account_user.owner?
        end
      end
      TableCell { Badge(variant: :outline) { @account_user.role.humanize } }
      TableCell(class: "text-right") do
        div(class: "flex items-center justify-end gap-2") do
          render_transfer_action(user) if @viewer_is_owner && !@account_user.owner?
        end
      end
    end
  end

  private

  def render_transfer_action(user)
    AlertDialog do
      AlertDialogTrigger do
        Button(variant: :outline, size: :sm) { "Make owner" }
      end
      AlertDialogContent do
        AlertDialogHeader do
          AlertDialogTitle { "Transfer ownership?" }
          AlertDialogDescription do
            plain "This will make #{user.full_name} the owner of \"#{@account.name}\". You will no longer be the owner."
          end
        end
        AlertDialogFooter do
          AlertDialogCancel(size: :sm) { "Cancel" }
          Form(action: transfer_ownership_account_path(@account), method: :post,
               data: { action: "turbo:submit-end->ruby-ui--alert-dialog#dismiss" }) do
            input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
            input(type: :hidden, name: "user_id", value: user.id)
            Button(type: :submit, size: :sm) { "Transfer" }
          end
        end
      end
    end
  end
end
