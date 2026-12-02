# frozen_string_literal: true

class Views::Shared::PublicHeader < Views::Base
  def view_template
    header(class: "border-b border-border") do
      div(class: "max-w-5xl mx-auto w-full px-4 h-16 flex items-center justify-between") do
        render_logo
        div(class: "flex items-center gap-2") do
          Link(href: contact_path, variant: :ghost, size: :sm) { "Contact Us" }
          if current_user.present?
            render Views::Home::ProfileMenu.new(user: current_user)
          else
            Link(href: new_user_session_path, variant: :ghost, size: :sm) { "Sign In" }
            Link(href: new_user_registration_path, variant: :primary, size: :sm) { "Get Started" }
          end
        end
      end
    end
  end

  private

  def render_logo
    a(href: root_path, class: "inline-flex items-center gap-2 text-foreground no-underline") do
      render Components::Logo.new(class_name: "size-8")
      span(class: "font-semibold text-lg") { "Wedclub" }
    end
  end
end
