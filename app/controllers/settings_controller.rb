class SettingsController < ApplicationController
  before_action :require_account
  before_action :require_event, if: :event_panel?

  PANELS = %w[profile email_preferences account members guest_categories entourage_tags supplier_categories switch_account].freeze
  EVENT_PANELS = %w[guest_categories entourage_tags supplier_categories].freeze

  def show
    render Views::Settings::Panel.new(panel: panel, body: body_view, account: current_account), layout: false
  end

  private

  def panel
    @panel ||= PANELS.include?(params[:panel]) ? params[:panel] : PANELS.first
  end

  def event_panel?
    EVENT_PANELS.include?(panel)
  end

  def body_view
    case panel
    when "profile"
      Views::Settings::ProfilePanel.new(user: current_user)
    when "email_preferences"
      Views::Settings::EmailPreferencesPanel.new(email_subscriptions: EmailSubscription.all_for(current_user))
    when "account"
      Views::Settings::AccountPanel.new(account: current_account, current_user: current_user)
    when "members"
      Views::Accounts::MembersList.new(account: current_account, current_user: current_user)
    when "guest_categories"
      Views::GuestCategories::Body.new(guest_categories: current_event.guest_categories.order(:name))
    when "entourage_tags"
      Views::EntourageTags::Body.new(entourage_tags: current_event.entourage_tags.order(:id))
    when "supplier_categories"
      Views::SupplierCategories::Body.new(supplier_categories: current_event.supplier_categories.order(:name))
    when "switch_account"
      Views::Settings::SwitchAccountPanel.new(accounts: current_user.accounts, current_account: current_account)
    end
  end
end
