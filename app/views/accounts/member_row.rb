# frozen_string_literal: true

class Views::Accounts::MemberRow < Views::Base
  def initialize(account:, account_user:, viewer_is_owner:)
    @account = account
    @account_user = account_user
    @viewer_is_owner = viewer_is_owner
  end

  def view_template
    user = @account_user.user

    div(class: "flex flex-col gap-3 rounded-lg border bg-muted/30 p-3 sm:flex-row sm:items-center") do
      div(class: "flex min-w-0 items-center gap-3 sm:flex-1") do
        Avatar(size: :md) do
          if user.avatar.attached?
            AvatarImage(src: rails_blob_path(user.avatar, disposition: :inline), alt: user.full_name)
          else
            AvatarFallback { user.initials }
          end
        end

        div(class: "min-w-0") do
          div(class: "flex flex-wrap items-center gap-1") do
            span(class: "font-medium") { user.full_name }
            Badge(variant: :outline) { @account_user.role.humanize }
            Badge(variant: :success) { "Owner" } if @account_user.owner?
            Badge(variant: :sky) { "Limited access" } if @account_user.limited_access?
          end
          p(class: "text-sm text-muted-foreground break-words") { user.email }
        end
      end

      if @viewer_is_owner && !@account_user.owner?
        div(class: "flex flex-wrap gap-2 sm:shrink-0") do
          render_access_action
          render_transfer_action(user)
        end
      end
    end
  end

  private

  def render_access_action
    next_access_level = @account_user.access_level_limited? ? "full" : "limited"

    Form(action: account_member_path(@account, @account_user), method: :post) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")
      input(type: :hidden, name: "account_user[access_level]", value: next_access_level)
      Button(type: :submit, variant: :outline, size: :sm, class: "shrink-0") do
        next_access_level == "full" ? "Give full access" : "Limit access"
      end
    end
  end

  def render_transfer_action(user)
    AlertDialog do
      AlertDialogTrigger do
        Button(variant: :outline, size: :sm, class: "shrink-0") { "Make owner" }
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
            Button(type: :submit, variant: :primary, size: :sm) { "Transfer" }
          end
        end
      end
    end
  end
end
