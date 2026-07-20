# frozen_string_literal: true

class Views::Users::Registrations::New < Views::Base
  def initialize(user:, account:, event:, account_user: AccountUser.new)
    @user = user
    @account = account
    @event = event
    @account_user = account_user
  end

  def view_template
    div(class: "min-h-screen bg-background py-12 px-4") do
      div(class: "mx-auto max-w-lg") do
        div(class: "mb-8 text-center") do
          a(href: root_path, class: "inline-flex items-center gap-2 text-foreground no-underline justify-center mb-4") do
            div(class: "h-10 w-10 rounded-full bg-primary flex items-center justify-center text-primary-foreground font-bold") { "W" }
            span(class: "font-semibold text-lg") { "WedClub" }
          end
          Heading(level: 1, class: "text-2xl") { "Create your account" }
          Text(class: "text-muted-foreground mt-1") { "Set up your wedding in minutes" }
        end

        div(class: "bg-card border border-border rounded-lg shadow-sm p-8") do
          render_flash
          Form(action: user_registration_path, method: :post, class: "space-y-8", data: { turbo: "false" }) do
            input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")

            section(class: "space-y-4") do
              div(class: "space-y-1") do
                Heading(level: 2) { "Your Profile" }
                Text(class: "text-sm text-muted-foreground") { "Tell us who you are." }
              end

              div(class: "grid grid-cols-1 sm:grid-cols-2 gap-4") do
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
              end

              div(class: "grid grid-cols-1 sm:grid-cols-2 gap-4") do
                FormField do
                  FormFieldLabel(for: "user_email", required: true) { "Email" }
                  Input(id: "user_email", type: :email, name: "user[email]", value: @user.email.to_s, autocomplete: "email", required: true)
                  FormFieldError { @user.errors[:email].first }
                end

                FormField do
                  FormFieldLabel(for: "user_phone") { "Phone" }
                  Input(id: "user_phone", type: :tel, name: "user[phone]", value: @user.phone.to_s, autocomplete: "tel", placeholder: "+63 917 123 4567")
                  FormFieldError { @user.errors[:phone].first }
                end
              end

              div(class: "grid grid-cols-1 sm:grid-cols-2 gap-4") do
                FormField do
                  FormFieldLabel(for: "user_password", required: true) { "Password" }
                  Input(id: "user_password", type: :password, name: "user[password]", autocomplete: "new-password", required: true)
                  FormFieldError { @user.errors[:password].first }
                end

                FormField do
                  FormFieldLabel(for: "user_password_confirmation", required: true) { "Confirm Password" }
                  Input(id: "user_password_confirmation", type: :password, name: "user[password_confirmation]", autocomplete: "new-password", required: true)
                  FormFieldError { @user.errors[:password_confirmation].first }
                end
              end

              FormField do
                FormFieldLabel(required: true) { "Your Role" }
                div(class: "flex gap-4") do
                  [ [ "bride", "Bride" ], [ "groom", "Groom" ] ].each do |value, label|
                    div(class: "flex items-center gap-2") do
                      RadioButton(id: "account_user_role_#{value}", name: "account_user[role]", value: value, required: true)
                      FormFieldLabel(for: "account_user_role_#{value}") { label }
                    end
                  end
                end
                FormFieldError { @account_user.errors[:role].first }
              end
            end

            Separator()

            section(class: "space-y-4") do
              div(class: "space-y-1") do
                Heading(level: 2) { "Your Event" }
                Text(class: "text-sm text-muted-foreground") { "You can change these details later." }
              end

              FormField do
                FormFieldLabel(for: "event_title", required: true) { "Event Name" }
                Input(id: "event_title", type: :text, name: "event[title]", value: @event.title.to_s, placeholder: "Smith & Jones Wedding", required: true)
                FormFieldError { @event.errors[:title].first || @account.errors[:name].first }
              end

              FormField do
                FormFieldLabel(for: "event_event_date") { "Event Date" }
                Input(id: "event_event_date", type: :date, name: "event[event_date]", value: @event.event_date&.to_date&.to_s)
                FormFieldError { @event.errors[:event_date].first }
              end
            end

            Button(type: :submit, variant: :primary, class: "w-full") { "Sign Up" }
          end

          div(class: "mt-6 text-center text-sm") do
            plain "Already have an account? "
            Link(href: new_user_session_path, variant: :ghost, size: :sm) { "Sign In" }
          end
        end
      end
    end
  end
end
