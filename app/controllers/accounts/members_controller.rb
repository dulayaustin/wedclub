class Accounts::MembersController < ApplicationController
  before_action :set_account
  before_action :require_owner
  before_action :set_account_user

  def update
    if @account_user.update(member_params)
      respond_with_updated(@account_user)
    else
      respond_with_update_error(alert: "Could not update member access.")
    end
  end

  private

  def set_account
    @account = current_user.accounts.find_by(id: params[:account_id])
    redirect_to app_home, alert: "Account not found." unless @account
  end

  def set_account_user
    @account_user = @account.account_users.where(owner: false).find_by(id: params[:id])
    return if @account_user

    respond_to do |format|
      format.turbo_stream { head :not_found }
      format.html { redirect_to app_home, alert: "Member not found." }
    end
  end

  def require_owner
    return if @account.owned_by?(current_user)

    respond_to do |format|
      format.turbo_stream { head :forbidden }
      format.html { redirect_to app_home, alert: "Only the owner can manage members." }
    end
  end

  def respond_with_updated(account_user)
    notice = account_user.limited_access? ? "#{account_user.user.full_name} now has limited access." : "#{account_user.user.full_name} now has full access."

    respond_to do |format|
      format.turbo_stream { render turbo_stream: [ members_list_stream, toast_stream(notice) ] }
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_update_error(alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ members_list_stream, toast_stream(alert, variant: :error) ], status: :unprocessable_content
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

  def member_params
    params.expect(account_user: [ :access_level ])
  end
end
