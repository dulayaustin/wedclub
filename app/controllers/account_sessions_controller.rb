class AccountSessionsController < ApplicationController
  def show
    redirect_to app_url(enter_account(requested_account || current_account || first_account))
  end

  def create
    account = current_user.accounts.find(params[:account_id])
    redirect_to enter_account(account)
  end

  def destroy
    clear_account_session
    clear_event_session
    redirect_to root_path
  end

  private

  def requested_account
    return if params[:account_id].blank?

    current_user.accounts.find_by(id: params[:account_id])
  end

  def first_account
    current_user.accounts.order(:created_at).first
  end
end
