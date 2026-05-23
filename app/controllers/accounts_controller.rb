class AccountsController < ApplicationController
  before_action :set_account, only: %i[update destroy]

  def index
    render Views::Accounts::Index.new(accounts: current_user.accounts)
  end

  def show
    @account = current_user.accounts.find(params[:id])
    render Views::Accounts::Show.new(account: @account)
  end

  def create
    result = Accounts::Create.new(user: current_user, params: account_params).call

    if result.success?
      account = result.account
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.remove("accounts-empty-row"),
            turbo_stream.append("accounts-table-body",
              render_to_string(Views::Accounts::Row.new(account: account,
                current_account: current_account), layout: false)),
            turbo_stream.replace("account-add-form",
              render_to_string(Views::Accounts::Form.new(account: Account.new,
                sheet_mode: true, form_id: "account-add-form"), layout: false))
          ]
        end
        format.html do
          set_account_session(account)
          redirect_to accounts_path
        end
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("account-add-form",
            render_to_string(Views::Accounts::Form.new(account: result.account,
              sheet_mode: true, form_id: "account-add-form"), layout: false)),
            status: :unprocessable_entity
        end
        format.html { render Views::Accounts::Index.new(accounts: current_user.accounts), status: :unprocessable_entity }
      end
    end
  end

  def update
    if @account.update(account_params)
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("account-row-#{@account.id}",
            render_to_string(Views::Accounts::Row.new(account: @account,
              current_account: current_account), layout: false))
        end
        format.html { redirect_to accounts_path }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("account-edit-form-#{@account.id}",
            render_to_string(Views::Accounts::Form.new(account: @account,
              sheet_mode: true, form_id: "account-edit-form-#{@account.id}"), layout: false)),
            status: :unprocessable_entity
        end
        format.html { redirect_to accounts_path, alert: "Could not update account." }
      end
    end
  end

  def destroy
    @account.destroy
    respond_to do |format|
      format.turbo_stream do
        streams = [ turbo_stream.remove("account-row-#{@account.id}") ]
        if current_user.accounts.empty?
          streams << turbo_stream.append("accounts-table-body",
            render_to_string(Views::Accounts::EmptyRow.new, layout: false))
        end
        render turbo_stream: streams
      end
      format.html { redirect_to accounts_path }
    end
  end

  private

  def set_account
    @account = current_user.accounts.find(params[:id])
  end

  def account_params
    params.expect(account: [ :name, :currency, :time_zone ])
  end
end
