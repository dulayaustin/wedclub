# frozen_string_literal: true

class Views::Settings::EmailPreferencesPanel < Views::Base
  def initialize(email_subscriptions:)
    @email_subscriptions = email_subscriptions
  end

  def view_template
    div(class: "space-y-6") do
      div do
        Heading(level: 2) { "Email Preferences" }
        Text(size: "2", weight: "muted") { "Choose which emails #{Wedclub::APP_NAME} sends you about our product" }
      end

      Card do
        CardContent(class: "divide-y p-0") do
          @email_subscriptions.each do |email_subscription|
            render Views::Settings::EmailPreferenceRow.new(email_subscription: email_subscription)
          end
        end
      end

      Text(size: "2", weight: "muted") do
        "Account and payment emails, like password resets and payment due reminders, are always sent."
      end
    end
  end
end
