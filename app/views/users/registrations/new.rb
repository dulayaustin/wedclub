# frozen_string_literal: true

class Views::Users::Registrations::New < Views::Base
  ROLE_OPTIONS = [ [ "bride", "Bride" ], [ "groom", "Groom" ], [ "coordinator", "Coordinator" ] ].freeze
  UNAVAILABLE_ROLES = [ "coordinator" ].freeze
  UNAVAILABLE_ROLE_MESSAGE = "Coming soon. For updates, reach out via our Contact Us page or email #{Views::LegalPages::Base::SUPPORT_EMAIL}."

  def initialize(user:, account:, event:, account_user: AccountUser.new(role: nil))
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
            render Components::Logo.new(class_name: "size-10")
            span(class: "font-semibold text-lg") { Wedclub::APP_NAME }
          end
          Heading(level: 1, class: "text-2xl") { "Create your account" }
          Text(class: "text-muted-foreground mt-1") { "Set up your wedding in minutes" }
        end

        div(class: "bg-card border border-border rounded-lg shadow-sm p-8") do
          Form(action: user_registration_path, method: :post, class: "space-y-8", data: { turbo: "false", controller: "business-fields" }) do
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

                render Views::Shared::PhoneField.new(record: @user, parent_param: "user")
              end

              div(class: "grid grid-cols-1 sm:grid-cols-2 gap-4") do
                render Views::Shared::PasswordField.new(
                  id: "user_password",
                  name: "user[password]",
                  label: "Password",
                  error: @user.errors[:password].first,
                  autocomplete: "new-password"
                )

                render Views::Shared::PasswordField.new(
                  id: "user_password_confirmation",
                  name: "user[password_confirmation]",
                  label: "Confirm Password",
                  error: @user.errors[:password_confirmation].first,
                  autocomplete: "new-password"
                )
              end

              FormField do
                FormFieldLabel(required: true) { "Your Role" }
                div(class: "flex gap-4") do
                  ROLE_OPTIONS.each do |value, label|
                    if UNAVAILABLE_ROLES.include?(value)
                      unavailable_role_option(value, label)
                    else
                      role_option(value, label)
                    end
                  end
                end
                FormFieldError { @account_user.errors[:role].first }
              end

              div(hidden: !coordinator?, data: { business_fields_target: "field" }) do
                FormField do
                  FormFieldLabel(for: "account_name", required: true) { "Business Name" }
                  Input(
                    id: "account_name",
                    type: :text,
                    name: "account[name]",
                    value: (@account.name.to_s if coordinator?),
                    placeholder: "Bloom & Vow Weddings",
                    required: coordinator?,
                    disabled: !coordinator?,
                    data: { business_fields_target: "input" }
                  )
                  FormFieldError { @account.errors[:name].first if coordinator? }
                end
              end
            end

            div(class: "space-y-8", hidden: coordinator?, data: { business_fields_target: "eventSection" }) do
              Separator()

              section(class: "space-y-4") do
                div(class: "space-y-1") do
                  Heading(level: 2) { "Your Event" }
                  Text(class: "text-sm text-muted-foreground") { "You can change these details later." }
                end

                FormField do
                  FormFieldLabel(for: "event_title", required: true) { "Event Name" }
                  Input(
                    id: "event_title",
                    type: :text,
                    name: "event[title]",
                    value: @event.title.to_s,
                    placeholder: "Austin & Racha's Wedding",
                    required: true,
                    disabled: coordinator?
                  )
                  FormFieldError { @event.errors[:title].first || (@account.errors[:name].first unless coordinator?) }
                end

                FormField do
                  FormFieldLabel(for: "event_event_date") { "Event Date" }
                  Input(
                    id: "event_event_date",
                    type: :date,
                    name: "event[event_date]",
                    value: @event.event_date&.to_date&.to_s,
                    disabled: coordinator?
                  )
                  FormFieldError { @event.errors[:event_date].first }
                end
              end
            end

            render Views::Shared::LegalConsentField.new(user: @user)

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

  private

  def role_option(value, label)
    div(class: "flex items-center gap-2") do
      RadioButton(
        id: "account_user_role_#{value}",
        name: "account_user[role]",
        value: value,
        required: true,
        checked: @account_user.role == value,
        data: { business_fields_target: "role", action: "change->business-fields#toggle" }
      )
      FormFieldLabel(for: "account_user_role_#{value}") { label }
    end
  end

  def unavailable_role_option(value, label)
    Tooltip do
      TooltipTrigger(class: "flex items-center gap-2 cursor-not-allowed", tabindex: 0) do
        RadioButton(id: "account_user_role_#{value}", name: "account_user[role]", value: value, disabled: true)
        FormFieldLabel(for: "account_user_role_#{value}", class: "opacity-50 cursor-not-allowed") { label }
      end
      TooltipContent(role: "tooltip") { UNAVAILABLE_ROLE_MESSAGE }
    end
  end

  def coordinator?
    @account_user.coordinator?
  end
end
