# frozen_string_literal: true

class Views::Settings::EmailPreferenceRow < Views::Base
  def self.dom_id(email_subscription) = "email-preference-#{email_subscription.category.dasherize}"

  def initialize(email_subscription:)
    @email_subscription = email_subscription
  end

  def view_template
    Form(
      id: self.class.dom_id(@email_subscription),
      action: email_subscription_path(@email_subscription.category),
      method: :post,
      class: "flex items-start justify-between gap-4 p-4",
      data: { controller: "auto-submit" }
    ) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")

      div(class: "min-w-0") do
        label(for: switch_id, class: "font-medium text-sm") { @email_subscription.category_name }
        Text(size: "2", weight: "muted") { @email_subscription.category_description }
      end

      Switch(
        id: switch_id,
        name: "email_subscription[subscribed]",
        checked: @email_subscription.subscribed?,
        aria: { label: @email_subscription.category_name },
        data: { action: "change->auto-submit#submit" }
      )
    end
  end

  private

  def switch_id = "#{self.class.dom_id(@email_subscription)}-switch"
end
