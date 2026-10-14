# frozen_string_literal: true

module Accounts
  class InviteCollaborator
    Result = Data.define(:success, :invite, :error) do
      def success? = success
    end

    def initialize(account:, inviter:, params:)
      @account = account
      @inviter = inviter
      @params  = params
    end

    def call
      email = @params[:email].to_s.strip.downcase
      invite = @account.account_collaborator_invites.find_or_initialize_by(email: email, accepted_at: nil)
      invite.role         = @params[:role]
      invite.access_level = @params[:access_level].presence || AccountCollaboratorInvite.default_access_level_for(invite.role)
      invite.inviter      = @inviter
      renew(invite) if invite.persisted?

      if invite.save
        AccountCollaboratorMailer.invite(invite).deliver_later
        Result.new(success: true, invite: invite, error: nil)
      else
        Result.new(success: false, invite: invite, error: invite.errors.full_messages.to_sentence)
      end
    end

    private

    def renew(invite)
      invite.expires_at = AccountCollaboratorInvite::EXPIRES_IN.from_now
      invite.token = AccountCollaboratorInvite.generate_unique_secure_token
    end
  end
end
