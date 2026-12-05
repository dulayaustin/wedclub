# frozen_string_literal: true

class Views::Settings::Panel < Views::Base
  NAV = [
    { key: "profile",             label: "Profile",             icon: "user-circle" },
    { key: "email_preferences",   label: "Email Preferences",   icon: "envelope" },
    { key: "account",             label: "Account Details",     icon: "identification" },
    { key: "members",             label: "Members",             icon: "users" },
    { key: "guest_categories",    label: "Guest Categories",    icon: "tag", event_scoped: true },
    { key: "entourage_tags",      label: "Entourage Tags",      icon: "user-group", event_scoped: true },
    { key: "supplier_categories", label: "Supplier Categories", icon: "tag", event_scoped: true },
    { key: "switch_account",      label: "Switch Account",      icon: "arrows-right-left" }
  ].freeze

  def self.account_name_dom_id = "settings-account-name"

  def initialize(panel:, body:, account:)
    @panel = panel
    @body = body
    @account = account
  end

  def view_template
    turbo_frame_tag "settings_panel" do
      div(class: "flex h-full min-h-0 flex-col") do
        DialogHeader(class: "shrink-0 border-b px-6 py-4 text-left") do
          DialogTitle { "Settings" }
          DialogDescription(id: self.class.account_name_dom_id) { @account.name }
        end

        div(class: "flex min-h-0 flex-1 flex-col md:flex-row") do
          render_nav
          div(class: "min-w-0 flex-1 overflow-y-auto p-6") { render @body }
        end
      end
    end
  end

  private

  def render_nav
    nav(
      aria: { label: "Settings sections" },
      class: "flex shrink-0 gap-1 overflow-x-auto border-b p-2 md:w-60 md:flex-col md:overflow-x-visible md:overflow-y-auto md:border-b-0 md:border-e"
    ) do
      NAV.each { |item| render_nav_link(item) unless item[:event_scoped] && current_event.nil? }
    end
  end

  def render_nav_link(item)
    active = item[:key] == @panel
    a(
      href: settings_path(panel: item[:key]),
      aria: { current: active ? "page" : nil },
      class: [
        "flex shrink-0 items-center gap-2 whitespace-nowrap rounded-md px-3 py-2 text-sm no-underline transition-colors",
        active ? "bg-accent font-medium text-accent-foreground" : "text-muted-foreground hover:bg-accent/50 hover:text-foreground"
      ]
    ) do
      heroicon item[:icon], variant: :outline, options: { class: "size-4 shrink-0" }
      span { item[:label] }
    end
  end
end
