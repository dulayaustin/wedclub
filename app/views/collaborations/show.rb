# frozen_string_literal: true

class Views::Collaborations::Show < Views::Base
  def initialize(invite:, current_user: nil, existing_user: false, user: nil)
    @invite = invite
    @current_user = current_user
    @existing_user = existing_user
    @user = user || User.new
  end

  def view_template
    div(class: "min-h-screen bg-background py-12 px-4") do
      div(class: "mx-auto max-w-lg") do
        render_header

        div(class: "bg-card border border-border rounded-lg shadow-sm p-8") do
          render_flash

          if @invite.nil? || !@invite.pending?
            render_invalid
          elsif @current_user
            render_accept_for_current_user
          elsif @existing_user
            render_sign_in_prompt
          else
            render_registration_form
          end
        end
      end
    end
  end

  private

  def render_header
    div(class: "mb-8 text-center") do
      a(href: root_path, class: "inline-flex items-center gap-2 text-foreground no-underline justify-center mb-4") do
        div(class: "h-10 w-10 rounded-full bg-primary flex items-center justify-center text-primary-foreground font-bold") { "W" }
        span(class: "font-semibold text-lg") { "WedClub" }
      end
      if @invite&.pending?
        Heading(level: 1, class: "text-2xl") { "You're invited" }
        Text(class: "text-muted-foreground mt-1") do
          plain "#{@invite.inviter.full_name} invited you to help manage "
          strong { @invite.account.name }
          plain " as #{@invite.role.humanize}."
        end
      end
    end
  end

  def render_invalid
    Heading(level: 2) { "This invite isn't available" }
    Text(class: "text-muted-foreground mt-2") do
      "It may have been revoked, already accepted, or expired. Ask the account owner to send a new one."
    end
  end

  def render_accept_for_current_user
    Text(class: "text-muted-foreground mb-6") do
      "You're signed in as #{@current_user.email}. Accept to join this account."
    end
    Form(action: accept_collaboration_path(token: @invite.token), method: :post, data: { turbo: "false" }) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      Button(type: :submit, variant: :primary, class: "w-full") { "Accept invite" }
    end
  end

  def render_sign_in_prompt
    Text(class: "text-muted-foreground mb-6") do
      "You already have a WedClub account for #{@invite.email}. Sign in to accept this invite."
    end
    Link(href: new_user_session_path, variant: :primary, class: "w-full") { "Sign in to accept" }
  end

  def render_registration_form
    Heading(level: 2) { "Create your account" }
    Text(class: "text-muted-foreground mt-1 mb-6") { "Set a password to join and start collaborating." }

    Form(action: accept_collaboration_path(token: @invite.token), method: :post, class: "space-y-6", data: { turbo: "false" }) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")

      FormField do
        FormFieldLabel(for: "user_email") { "Email" }
        Input(id: "user_email", type: :email, name: "user[email]", value: @invite.email, readonly: true)
        FormFieldError { @user.errors[:email].first }
      end

      FormField do
        FormFieldLabel(for: "user_first_name", required: true) { "First Name" }
        Input(id: "user_first_name", type: :text, name: "user[first_name]", value: @user.first_name.to_s, required: true)
        FormFieldError { @user.errors[:first_name].first }
      end

      FormField do
        FormFieldLabel(for: "user_last_name", required: true) { "Last Name" }
        Input(id: "user_last_name", type: :text, name: "user[last_name]", value: @user.last_name.to_s, required: true)
        FormFieldError { @user.errors[:last_name].first }
      end

      FormField do
        FormFieldLabel(for: "user_password", required: true) { "Password" }
        Input(id: "user_password", type: :password, name: "user[password]", required: true)
        FormFieldError { @user.errors[:password].first }
      end

      FormField do
        FormFieldLabel(for: "user_password_confirmation", required: true) { "Password Confirmation" }
        Input(id: "user_password_confirmation", type: :password, name: "user[password_confirmation]", required: true)
        FormFieldError { @user.errors[:password_confirmation].first }
      end

      Button(type: :submit, variant: :primary, class: "w-full") { "Join account" }
    end
  end
end
