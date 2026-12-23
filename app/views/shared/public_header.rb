# frozen_string_literal: true

class Views::Shared::PublicHeader < Views::Base
  NavigationLink = Data.define(:label, :route)

  NAVIGATION_LINKS = [
    NavigationLink.new(label: "Contact Us", route: :contact_path)
  ].freeze

  def view_template
    header(class: "border-b border-border") do
      div(class: "max-w-5xl mx-auto w-full px-4 h-16 flex items-center justify-between gap-4") do
        div(class: "flex items-center gap-8") do
          render_logo
          render_desktop_navigation
        end
        div(class: "flex items-center gap-2") do
          render_account_actions
          render_mobile_navigation
        end
      end
    end
  end

  private

  def render_logo
    a(href: root_path, class: "inline-flex items-center gap-2 text-foreground no-underline") do
      render Components::Logo.new(class_name: "size-8")
      span(class: "font-semibold text-lg") { Wedclub::APP_NAME }
    end
  end

  def render_desktop_navigation
    nav(aria_label: "Site", class: "hidden md:flex items-center gap-6") do
      NAVIGATION_LINKS.each do |navigation_link|
        a(href: navigation_href(navigation_link),
          class: "text-sm font-medium text-muted-foreground no-underline transition-colors hover:text-foreground") do
          navigation_link.label
        end
      end
    end
  end

  def render_account_actions
    if current_user.present?
      render Views::Home::ProfileMenu.new(user: current_user)
    else
      Link(href: new_user_session_path, variant: :outline, size: :sm) { "Sign In" }
      Link(href: new_user_registration_path, variant: :primary, size: :sm) { "Get Started" }
    end
  end

  def render_mobile_navigation
    nav(aria_label: "Site", class: "md:hidden") do
      DropdownMenu(modal: false, options: { placement: "bottom-end" }) do
        DropdownMenuTrigger do
          button(type: "button",
            aria_label: "Site menu",
            aria_haspopup: "menu",
            class: "inline-flex h-8 w-8 cursor-pointer items-center justify-center rounded-md text-foreground " \
                   "hover:bg-accent focus-visible:outline-none focus-visible:ring-1 focus-visible:ring-ring") do
            heroicon "bars-3", variant: :outline, options: { class: "size-5" }
          end
        end
        DropdownMenuContent(class: "w-48") do
          NAVIGATION_LINKS.each do |navigation_link|
            DropdownMenuItem(href: navigation_href(navigation_link)) { navigation_link.label }
          end
        end
      end
    end
  end

  def navigation_href(navigation_link)
    public_send(navigation_link.route)
  end
end
