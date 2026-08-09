# frozen_string_literal: true

class Users::PasswordsController < Devise::PasswordsController
  include PublicSurface

  def new
    self.resource = resource_class.new
    render Views::Users::Passwords::New.new(user: self.resource)
  end

  def create
    self.resource = resource_class.send_reset_password_instructions(resource_params)
    if successfully_sent?(resource)
      redirect_to new_user_session_path, notice: "Password reset instructions sent to your email."
    else
      render Views::Users::Passwords::New.new(user: self.resource), status: :unprocessable_content
    end
  end

  def edit
    self.resource = resource_class.new
    resource.reset_password_token = params[:reset_password_token]
    render Views::Users::Passwords::Edit.new(user: self.resource)
  end

  def update
    self.resource = resource_class.reset_password_by_token(resource_params)

    if resource.errors.empty?
      resource.unlock_access! if unlockable?(resource)
      redirect_to new_user_session_path, notice: "Your password has been changed successfully. Please sign in."
    else
      resource.reset_password_token = resource_params[:reset_password_token]
      render Views::Users::Passwords::Edit.new(user: self.resource), status: :unprocessable_content
    end
  end
end
