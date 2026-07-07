# frozen_string_literal: true

class Views::Users::Passwords::Edit < Views::Base
  def initialize(user:)
    @user = user
  end

  def view_template
    div(class: "container mx-auto py-10 px-4 max-w-md") do
      div(class: "mb-6 flex items-center gap-4") do
        Heading(level: 1) { "Change Password" }
      end

      render_flash
      Form(action: user_password_path, method: :put, class: "space-y-4") do
        input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
        input(type: :hidden, name: "user[reset_password_token]", value: @user.reset_password_token)

        FormField do
          FormFieldLabel(for: "user_password", required: true) { "New Password" }
          Input(id: "user_password", type: :password, name: "user[password]", autocomplete: "new-password", required: true)
          FormFieldError { @user.errors[:password].first } if @user.errors[:password].any?
        end

        FormField do
          FormFieldLabel(for: "user_password_confirmation", required: true) { "Confirm New Password" }
          Input(id: "user_password_confirmation", type: :password, name: "user[password_confirmation]", autocomplete: "new-password", required: true)
          FormFieldError { @user.errors[:password_confirmation].first } if @user.errors[:password_confirmation].any?
        end

        Button(type: :submit, variant: :primary, class: "w-full") { "Change My Password" }
      end
    end
  end
end
