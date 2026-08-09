# frozen_string_literal: true

class Views::Accounts::MembersList < Views::Base
  def self.dom_id = "account-members"

  def initialize(account:, current_user:)
    @account = account
    @current_user = current_user
  end

  def view_template
    viewer_is_owner = @account.owned_by?(@current_user)
    members = @account.account_users.includes(:user).to_a
    invites = @account.account_collaborator_invites.pending.order(:created_at).to_a

    div(id: self.class.dom_id, class: "space-y-6") do
      div(class: "flex items-start justify-between gap-3") do
        div do
          Heading(level: 2) { "Members" }
          Text(size: "2", weight: "muted") do
            "#{members.size} #{'person'.pluralize(members.size)} with access to this account"
          end
        end
        invite_sheet if viewer_is_owner
      end

      div(class: "space-y-3") do
        members.each do |account_user|
          render Views::Accounts::MemberRow.new(
            account:         @account,
            account_user:    account_user,
            viewer_is_owner: viewer_is_owner
          )
        end
      end

      render_pending_invites(invites, viewer_is_owner) if invites.any?
    end
  end

  private

  def invite_sheet
    Sheet do
      SheetTrigger do
        Button(variant: :primary, class: "gap-1.5 shrink-0") do
          heroicon "user-plus", variant: :outline, options: { class: "size-4" }
          plain "Invite"
        end
      end
      SheetContent(side: :right, class: "sm:max-w-lg") do
        SheetHeader do
          SheetTitle { "Invite collaborator" }
          SheetDescription { "Invite your partner or a coordinator to help manage this account." }
        end
        SheetMiddle do
          render Views::Accounts::CollaboratorForm.new(
            account: @account,
            form_id: Views::Accounts::CollaboratorForm.dom_id
          )
        end
      end
    end
  end

  def render_pending_invites(invites, viewer_is_owner)
    Card do
      CardHeader do
        CardTitle { "Pending invites" }
        CardDescription { "#{invites.size} #{'invite'.pluralize(invites.size)} awaiting acceptance" }
      end

      CardContent(class: "space-y-3") do
        invites.each { |invite| render_invite(invite, viewer_is_owner) }
      end
    end
  end

  def render_invite(invite, viewer_is_owner)
    div(class: "flex flex-col gap-3 rounded-lg border border-dashed bg-muted/20 p-3 sm:flex-row sm:items-center") do
      div(class: "flex min-w-0 items-center gap-3 sm:flex-1") do
        div(class: "flex size-10 shrink-0 items-center justify-center rounded-full bg-muted text-muted-foreground") do
          heroicon "envelope", variant: :outline, options: { class: "size-5" }
        end

        div(class: "min-w-0") do
          p(class: "font-medium break-words") { invite.email }
          div(class: "mt-1 flex flex-wrap items-center gap-1") do
            Badge(variant: :outline) { invite.role.humanize }
            Badge(variant: :warning) { "Pending" }
          end
        end
      end

      if viewer_is_owner
        div(class: "sm:shrink-0") { render_revoke_action(invite) }
      end
    end
  end

  def render_revoke_action(invite)
    AlertDialog do
      AlertDialogTrigger do
        Button(variant: :destructive, size: :sm, class: "shrink-0") { "Revoke" }
      end
      AlertDialogContent do
        AlertDialogHeader do
          AlertDialogTitle { "Revoke invite?" }
          AlertDialogDescription do
            plain "This will cancel the invite sent to #{invite.email}."
          end
        end
        AlertDialogFooter do
          AlertDialogCancel(size: :sm) { "Cancel" }
          Form(action: account_collaborator_path(@account, invite), method: :post,
               data: { action: "turbo:submit-end->ruby-ui--alert-dialog#dismiss" }) do
            input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
            input(type: :hidden, name: "_method", value: "delete")
            Button(type: :submit, variant: :destructive, size: :sm) { "Revoke" }
          end
        end
      end
    end
  end
end
