# frozen_string_literal: true

class Views::EmailUnsubscribes::Show < Views::Base
  def initialize(email_subscription:, token:)
    @email_subscription = email_subscription
    @token = token
  end

  def view_template
    div(class: "min-h-screen bg-background py-12 px-4") do
      div(class: "mx-auto max-w-lg") do
        render_header

        div(class: "bg-card border border-border rounded-lg shadow-sm p-8") do
          if @email_subscription.nil?
            render_invalid
          elsif @email_subscription.subscribed?
            render_unsubscribe_prompt
          else
            render_unsubscribed
          end
        end
      end
    end
  end

  private

  def render_header
    div(class: "mb-8 text-center") do
      a(href: root_path, class: "inline-flex items-center gap-2 text-foreground no-underline justify-center mb-4") do
        render Components::Logo.new(class_name: "size-10")
        span(class: "font-semibold text-lg") { Wedclub::APP_NAME }
      end
      Heading(level: 1, class: "text-2xl") { @email_subscription&.category_name || "Email preferences" }
    end
  end

  def render_invalid
    Heading(level: 2) { "This link isn't valid" }
    Text(class: "text-muted-foreground mt-2") do
      "Use the unsubscribe link from your most recent #{Wedclub::APP_NAME} email."
    end
  end

  def render_unsubscribe_prompt
    Text(class: "text-muted-foreground mb-6") do
      plain "Stop sending #{@email_subscription.category_name.downcase} to "
      strong { @email_subscription.user.email }
      plain "? You'll still get account and payment emails."
    end
    subscription_form(method: :post, label: "Unsubscribe")
  end

  def render_unsubscribed
    Text(class: "text-muted-foreground mb-6") do
      plain "You won't receive #{@email_subscription.category_name.downcase} at "
      strong { @email_subscription.user.email }
      plain "."
    end
    subscription_form(method: :delete, label: "Resubscribe", variant: :outline)
  end

  def subscription_form(method:, label:, variant: :primary)
    Form(action: email_unsubscribe_path(token: @token), method: :post, data: { turbo: "false" }) do
      input(type: :hidden, name: "_method", value: method, autocomplete: "off") if method != :post
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      Button(type: :submit, variant: variant, class: "w-full") { label }
    end
  end
end
