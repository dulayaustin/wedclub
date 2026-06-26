class Accounts::CollaboratorsController < ApplicationController
  before_action :set_account
  before_action :require_owner

  def create
    result = Accounts::InviteCollaborator.new(
      account: @account, inviter: current_user, params: collaborator_params
    ).call

    respond_to do |format|
      if result.success?
        format.turbo_stream do
          render turbo_stream: [
            replace_members_stream,
            turbo_stream.replace("collaborator-add-form",
              render_to_string(Views::Accounts::CollaboratorForm.new(account: @account,
                invite: AccountCollaboratorInvite.new, form_id: "collaborator-add-form"), layout: false))
          ]
        end
        format.html { redirect_to account_path(@account), notice: "Invite sent to #{result.invite.email}." }
      else
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("collaborator-add-form",
            render_to_string(Views::Accounts::CollaboratorForm.new(account: @account,
              invite: result.invite, form_id: "collaborator-add-form"), layout: false)),
            status: :unprocessable_entity
        end
        format.html { redirect_to account_path(@account), alert: result.error }
      end
    end
  end

  def destroy
    invite = @account.account_collaborator_invites.find(params[:id])
    invite.destroy

    respond_to do |format|
      format.turbo_stream { render turbo_stream: replace_members_stream }
      format.html { redirect_to account_path(@account), notice: "Invite revoked." }
    end
  end

  private

  def set_account
    @account = current_user.accounts.find(params[:account_id])
  end

  def require_owner
    return if @account.owned_by?(current_user)

    respond_to do |format|
      format.turbo_stream { head :forbidden }
      format.html { redirect_to account_path(@account), alert: "Only the owner can manage collaborators." }
    end
  end

  def replace_members_stream
    turbo_stream.replace("account-members",
      render_to_string(Views::Accounts::MembersList.new(account: @account, current_user: current_user), layout: false))
  end

  def collaborator_params
    params.expect(account_collaborator_invite: [ :email, :role ])
  end
end
