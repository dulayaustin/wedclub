# frozen_string_literal: true

class Users::RegistrationsController < Devise::RegistrationsController
  include PublicSurface

  before_action :configure_sign_up_params, only: [ :create ]

  def new
    self.resource = resource_class.new
    render Views::Users::Registrations::New.new(
      user: self.resource, account: Account.new, event: Event.new
    )
  end

  def create
    result = Registrations::Create.new(
      user_params:         sign_up_params,
      account_params:      account_params,
      event_params:        event_params,
      account_user_params: account_user_params
    ).call

    if result.success?
      self.resource = result.user
      redirect_to new_user_session_path,
                  notice: "A confirmation email has been sent. Please confirm your email before signing in."
    else
      self.resource = result.user
      render Views::Users::Registrations::New.new(
        user: result.user, account: result.account, event: result.event, account_user: result.account_user
      ), status: :unprocessable_content
    end
  end

  def destroy
    redirect_to app_home, alert: "Delete your account from Settings › Profile."
  end

  protected

  def configure_sign_up_params
    devise_parameter_sanitizer.permit(:sign_up, keys: [ :first_name, :last_name, :phone, :terms_accepted ])
  end

  private

  def account_params
    return { name: params.dig(:event, :title), kind: :couple } unless coordinator_signup?

    { name: params.dig(:account, :name), kind: :business }
  end

  def coordinator_signup?
    account_user_params[:role] == "coordinator"
  end

  def event_params
    return {} if coordinator_signup?

    params.expect(event: [ :title, :event_date ])
  end

  def account_user_params
    params.expect(account_user: [ :role ])
  end
end
