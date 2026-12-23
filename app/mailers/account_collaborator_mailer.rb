class AccountCollaboratorMailer < ApplicationMailer
  def invite(invite)
    @invite  = invite
    @account = invite.account
    @inviter = invite.inviter
    @role    = invite.role.humanize
    @url     = collaboration_url(token: invite.token)

    mail(to: invite.email, subject: "You're invited to help manage #{@account.name} on #{Wedclub::APP_NAME}")
  end
end
