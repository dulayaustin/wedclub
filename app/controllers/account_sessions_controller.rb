class AccountSessionsController < ApplicationController
  def show
    redirect_to app_url(enter_account_path(current_account || current_user.accounts.first))
  end

  def create
    account = current_user.accounts.find(params[:account_id])
    redirect_to enter_account_path(account)
  end

  def destroy
    clear_account_session
    clear_event_session
    redirect_to accounts_path
  end
end
