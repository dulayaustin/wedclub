class Accounts::CollaboratorsController < ApplicationController
  before_action :set_account
  before_action :require_owner
  before_action :require_turbo_frame, only: :new

  def new
    render_sheet_panel(
      frame_id: Views::Accounts::CollaboratorForm.frame_id,
      content:  Views::Accounts::CollaboratorForm.new(
        account: @account,
        invite:  blank_invite,
        form_id: Views::Accounts::CollaboratorForm.dom_id
      )
    )
  end

  def create
    result = Accounts::InviteCollaborator.new(
      account: @account, inviter: current_user, params: collaborator_params
    ).call

    if result.success?
      respond_with_created(result.invite)
    else
      respond_with_form_error(result.invite, alert: result.error)
    end
  end

  def destroy
    invite = @account.account_collaborator_invites.find(params[:id])
    invite.destroy

    respond_with_destroyed
  end

  private

  def set_account
    @account = current_user.accounts.find(params[:account_id])
  end

  def require_owner
    return if @account.owned_by?(current_user)

    respond_to do |format|
      format.turbo_stream { head :forbidden }
      format.html { redirect_to app_home, alert: "Only the owner can manage collaborators." }
    end
  end

  def sheet_frame_fallback_path = settings_path

  def respond_with_created(invite)
    notice = "Invite sent to #{invite.email}."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          members_list_stream,
          collaborator_form_stream(blank_invite),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_destroyed
    notice = "Invite deleted."

    respond_to do |format|
      format.turbo_stream { render turbo_stream: [ members_list_stream, toast_stream(notice) ] }
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_form_error(invite, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ collaborator_form_stream(invite), toast_stream(alert, variant: :error) ],
               status: :unprocessable_content
      end
      format.html { redirect_to app_home, alert: alert }
    end
  end

  def members_list_stream
    replace_view(
      Views::Accounts::MembersList.dom_id,
      Views::Accounts::MembersList.new(account: @account, current_user: current_user)
    )
  end

  def collaborator_form_stream(invite)
    replace_view(
      Views::Accounts::CollaboratorForm.dom_id,
      Views::Accounts::CollaboratorForm.new(
        account: @account,
        invite:  invite,
        form_id: Views::Accounts::CollaboratorForm.dom_id
      )
    )
  end

  def blank_invite
    AccountCollaboratorInvite.new(access_level: AccountCollaboratorInvite.default_access_level_for(:coordinator))
  end

  def collaborator_params
    params.expect(account_collaborator_invite: [ :email, :role, :access_level ])
  end
end
