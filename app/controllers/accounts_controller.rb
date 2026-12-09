class AccountsController < ApplicationController
  before_action :set_account, only: %i[edit update transfer_ownership]
  before_action :require_owner, only: %i[edit update transfer_ownership]
  before_action :require_turbo_frame, only: :edit

  def edit
    render_sheet_panel(
      frame_id: Views::Accounts::Form.frame_id,
      content:  Views::Accounts::Form.new(account: @account, form_id: Views::Accounts::Form.dom_id)
    )
  end

  def update
    if @account.update(account_params)
      respond_with_updated(@account)
    else
      respond_with_form_error(@account, alert: "Could not update account.")
    end
  end

  def transfer_ownership
    new_owner = User.find(params[:user_id])
    result = Accounts::TransferOwnership.new(account: @account, new_owner: new_owner).call

    if result.success?
      respond_with_transferred(new_owner)
    else
      respond_with_transfer_error(alert: result.error)
    end
  end

  private

  def set_account
    @account = current_user.accounts.find(params[:id])
  end

  def sheet_frame_fallback_path = settings_path

  def require_owner
    return if @account.owned_by?(current_user)

    respond_to do |format|
      format.turbo_stream { head :forbidden }
      format.html { redirect_to app_home, alert: "Only the owner can do that." }
    end
  end

  def respond_with_updated(account)
    notice = "Account updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ account_panel_stream(account), account_name_stream(account), toast_stream(notice) ]
      end
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_form_error(account, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ account_form_stream(account), toast_stream(alert, variant: :error) ],
               status: :unprocessable_content
      end
      format.html { redirect_to app_home, alert: alert }
    end
  end

  def respond_with_transferred(new_owner)
    notice = "Ownership transferred to #{new_owner.full_name}."

    respond_to do |format|
      format.turbo_stream { render turbo_stream: [ members_list_stream(@account), toast_stream(notice) ] }
      format.html { redirect_to app_home, notice: notice }
    end
  end

  def respond_with_transfer_error(alert:)
    respond_to do |format|
      format.turbo_stream { redirect_to app_home, alert: alert }
      format.html         { redirect_to app_home, alert: alert }
    end
  end

  def account_panel_stream(account)
    replace_view(
      Views::Settings::AccountPanel.dom_id,
      Views::Settings::AccountPanel.new(account: account, current_user: current_user),
      method: :morph
    )
  end

  def account_name_stream(account)
    turbo_stream.update(Views::Settings::Panel.account_name_dom_id, ERB::Util.html_escape(account.name))
  end

  def account_form_stream(account)
    replace_view(
      Views::Accounts::Form.dom_id,
      Views::Accounts::Form.new(account: account, form_id: Views::Accounts::Form.dom_id)
    )
  end

  def members_list_stream(account)
    replace_view(
      Views::Accounts::MembersList.dom_id,
      Views::Accounts::MembersList.new(account: account, current_user: current_user)
    )
  end

  def account_params
    params.expect(account: [ :name, :currency, :time_zone ])
  end
end
