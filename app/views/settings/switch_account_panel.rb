# frozen_string_literal: true

class Views::Settings::SwitchAccountPanel < Views::Base
  def initialize(accounts:, current_account:)
    @accounts = accounts
    @current_account = current_account
  end

  def view_template
    div(class: "space-y-6") do
      div do
        Heading(level: 2) { "Switch Account" }
        Text(size: "2", weight: "muted") { "Choose which account you're working in" }
      end

      div(class: "space-y-3") do
        @accounts.each { |account| render_account(account) }
      end
    end
  end

  private

  def render_account(account)
    active = @current_account&.id == account.id

    div(
      id: "settings-account-#{account.id}",
      class: [ "flex flex-wrap items-center justify-between gap-3 rounded-lg border p-3", active ? "bg-muted/50" : nil ]
    ) do
      div(class: "min-w-0") do
        div(class: "flex flex-wrap items-center gap-2") do
          span(class: "font-medium break-words") { account.name }
          Badge(variant: :outline) { "Selected" } if active
          Badge(variant: :success) { "Owner" } if account.owned_by?(current_user)
        end
        Text(size: "1", weight: "muted") { format_event_date(account.created_at, zone: account.time_zone) }
      end

      render_select_form(account) unless active
    end
  end

  def render_select_form(account)
    Form(action: account_session_path, method: :post, data: { turbo_frame: "_top" }) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "account_id", value: account.id)
      Button(type: :submit, variant: :outline, size: :sm) { "Select" }
    end
  end
end
