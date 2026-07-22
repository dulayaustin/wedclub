# frozen_string_literal: true

class Views::Accounts::MembersList < Views::Base
  def initialize(account:, current_user:)
    @account = account
    @current_user = current_user
  end

  def view_template
    viewer_is_owner = @account.owned_by?(@current_user)

    div(id: "account-members") do
      if viewer_is_owner
        div(class: "flex justify-end mb-4") do
          Sheet do
            SheetTrigger do
              Button(variant: :primary) { "Invite collaborator" }
            end
            SheetContent(side: :right, class: "sm:max-w-lg") do
              SheetHeader do
                SheetTitle { "Invite collaborator" }
                SheetDescription { "Invite your partner or a coordinator to help manage this account." }
              end
              SheetMiddle do
                render Views::Accounts::CollaboratorForm.new(
                  account: @account,
                  form_id: "collaborator-add-form"
                )
              end
            end
          end
        end
      end

      Table do
        TableHeader(class: "hidden md:table-header-group") do
          TableRow do
            TableHead { "Name" }
            TableHead { "Role" }
            TableHead(class: "w-px") do
              span(class: "sr-only") { "Actions" }
            end
          end
        end
        TableBody do
          @account.account_users.includes(:user).each do |account_user|
            render Views::Accounts::MemberRow.new(
              account: @account,
              account_user: account_user,
              viewer_is_owner: viewer_is_owner
            )
          end
        end
      end

      render_pending_invites(viewer_is_owner)
    end
  end

  private

  def render_pending_invites(viewer_is_owner)
    invites = @account.account_collaborator_invites.pending.order(:created_at)
    return if invites.empty?

    div(class: "mt-8") do
      Heading(level: 3, class: "mb-4 text-base") { "Pending invites" }
      Table do
        TableHeader(class: "hidden md:table-header-group") do
          TableRow do
            TableHead { "Email" }
            TableHead { "Role" }
            TableHead { "Status" }
            TableHead(class: "w-px") do
              span(class: "sr-only") { "Actions" }
            end
          end
        end
        TableBody do
          invites.each do |invite|
            TableRow do
              TableCell(class: "align-top md:align-middle") do
                div(class: "break-all") { invite.email }

                div(class: "md:hidden mt-1 flex flex-wrap items-center gap-1") do
                  Badge(variant: :outline) { invite.role.humanize }
                  Badge(variant: :warning) { "Pending" }
                end
              end
              TableCell(class: "hidden md:table-cell") { Badge(variant: :outline) { invite.role.humanize } }
              TableCell(class: "hidden md:table-cell") { Badge(variant: :warning) { "Pending" } }
              TableCell(class: "text-right align-top md:align-middle") do
                div(class: "flex items-center justify-end gap-1 md:flex-nowrap md:gap-2") do
                  render_revoke_action(invite) if viewer_is_owner
                end
              end
            end
          end
        end
      end
    end
  end

  def render_revoke_action(invite)
    AlertDialog do
      AlertDialogTrigger do
        Button(variant: :destructive, size: :sm) { "Revoke" }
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
            Button(type: :submit, size: :sm) { "Revoke" }
          end
        end
      end
    end
  end
end
