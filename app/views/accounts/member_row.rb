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
      TableCell(class: "align-top md:align-middle") do
        div(class: "flex flex-wrap items-center gap-2") do
          plain user.full_name
          Badge(variant: :success) { "Owner" } if @account_user.owner?
        end

        div(class: "md:hidden mt-1") { role_badge }
      end
      TableCell(class: "hidden md:table-cell") { role_badge }
      TableCell(class: "text-right align-top md:align-middle") do
        div(class: "flex items-center justify-end gap-1 md:flex-nowrap md:gap-2") do
          render_transfer_action(user) if @viewer_is_owner && !@account_user.owner?
        end
      end
    end
  end

  private

  def role_badge
    Badge(variant: :outline) { @account_user.role.humanize }
  end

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
