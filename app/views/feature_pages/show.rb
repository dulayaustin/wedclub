# frozen_string_literal: true

class Views::FeaturePages::Show < Views::Base
  def initialize(feature_page:)
    @feature_page = feature_page
  end

  def view_template
    div(class: "min-h-screen flex flex-col bg-background") do
      render Views::Shared::PublicHeader.new
      render_hero
      render_sections
      render Views::Shared::PublicFaq.new(faqs: @feature_page.faqs)
      render_call_to_action
      render Views::Shared::PublicFooter.new
    end
  end

  private

  def render_hero
    section do
      div(class: "max-w-3xl mx-auto w-full px-4 py-16 sm:py-20 text-center") do
        div(class: "h-12 w-12 mx-auto rounded-lg bg-primary/10 text-primary flex items-center justify-center mb-6") do
          heroicon @feature_page.icon, variant: :outline, options: { class: "size-6" }
        end
        Heading(level: 1, class: "text-3xl sm:text-4xl font-bold tracking-tight mb-4") { @feature_page.heading }
        Text(class: "text-lg text-muted-foreground mb-8") { @feature_page.intro }
        render_sign_up_link
      end
    end
  end

  def render_sections
    section(class: "border-t border-border bg-card/30") do
      div(class: "max-w-5xl mx-auto w-full px-4 py-16 grid gap-6 sm:grid-cols-2") do
        @feature_page.sections.each do |feature_section|
          div(class: "bg-card border border-border rounded-lg p-6") do
            Heading(level: 2, class: "text-lg mb-2") { feature_section.heading }
            Text(class: "text-sm text-muted-foreground") { feature_section.body }
          end
        end
      end
    end
  end

  def render_call_to_action
    section(class: "border-t border-border bg-card/30") do
      div(class: "max-w-3xl mx-auto w-full px-4 py-16 text-center") do
        Heading(level: 2, class: "text-2xl font-semibold mb-3") { "Start planning your wedding for free" }
        Text(class: "text-muted-foreground mb-6") do
          "Budget, guest list, checklist, venues, suppliers and payments in one place. Free to use until our own wedding day."
        end
        render_sign_up_link
      end
    end
  end

  def render_sign_up_link
    if current_user.present?
      Link(href: account_session_path, variant: :primary, size: :lg) { "Go to your account" }
    else
      Link(href: new_user_registration_path, variant: :primary, size: :lg) { "Get started for free" }
    end
  end
end
