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

        render Views::Shared::PasswordField.new(
          id: "user_password",
          name: "user[password]",
          label: "New Password",
          error: @user.errors[:password].first,
          autocomplete: "new-password"
        )

        render Views::Shared::PasswordField.new(
          id: "user_password_confirmation",
          name: "user[password_confirmation]",
          label: "Confirm New Password",
          error: @user.errors[:password_confirmation].first,
          autocomplete: "new-password"
        )

        Button(type: :submit, variant: :primary, class: "w-full") { "Change My Password" }
      end
    end
  end
end
