# frozen_string_literal: true

class Views::Shared::PublicFooter < Views::Base
  def view_template
    footer(class: "border-t border-border") do
      div(class: "max-w-5xl mx-auto w-full px-4 py-8 flex flex-col gap-6") do
        nav(aria_label: "Features", class: "flex flex-wrap gap-x-6 gap-y-2") do
          FeaturePage.all.each do |feature_page|
            a(href: feature_page.path, class: "text-sm text-muted-foreground hover:text-foreground") { feature_page.name }
          end
        end
        div(class: "flex items-center justify-between") do
          Text(class: "text-sm text-muted-foreground") { "© #{Date.current.year} wedclub · Free wedding planner made in the Philippines" }
          Link(href: new_user_session_path, variant: :ghost, size: :sm) { "Sign In" } unless current_user.present?
        end
      end
    end
  end
end
