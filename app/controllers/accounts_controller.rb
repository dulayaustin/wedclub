class AccountsController < ApplicationController
  before_action :set_account, only: %i[update transfer_ownership]
  before_action :require_owner, only: %i[update transfer_ownership]

  def update
    if @account.update(account_params)
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [ account_panel_stream, account_name_stream ]
        end
        format.html { redirect_to app_home }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: account_form_stream, status: :unprocessable_content
        end
        format.html { redirect_to app_home, alert: "Could not update account." }
      end
    end
  end

  def transfer_ownership
    new_owner = User.find(params[:user_id])
    result = Accounts::TransferOwnership.new(account: @account, new_owner: new_owner).call

    respond_to do |format|
      if result.success?
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("account-members",
            render_to_string(Views::Accounts::MembersList.new(account: @account,
              current_user: current_user), layout: false))
        end
        format.html { redirect_to app_home, notice: "Ownership transferred to #{new_owner.full_name}." }
      else
        format.turbo_stream { redirect_to app_home, alert: result.error }
        format.html { redirect_to app_home, alert: result.error }
      end
    end
  end

  private

  def set_account
    @account = current_user.accounts.find(params[:id])
  end

  def account_panel_stream
    turbo_stream.replace("account-details",
      render_to_string(Views::Settings::AccountPanel.new(account: @account,
        current_user: current_user), layout: false))
  end

  def account_name_stream
    turbo_stream.update("settings-account-name", ERB::Util.html_escape(@account.name))
  end

  def account_form_stream
    turbo_stream.replace("account-settings-form",
      render_to_string(Views::Accounts::Form.new(account: @account,
        form_id: "account-settings-form"), layout: false))
  end

  def require_owner
    return if @account.owned_by?(current_user)

    respond_to do |format|
      format.turbo_stream { head :forbidden }
      format.html { redirect_to app_home, alert: "Only the owner can do that." }
    end
  end

  def account_params
    params.expect(account: [ :name, :currency, :time_zone ])
  end
end
