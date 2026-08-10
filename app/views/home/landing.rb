# frozen_string_literal: true

class Views::Home::Landing < Views::Base
  FEATURES = [
    {
      icon: "users",
      title: "Guest management",
      body: "Track RSVPs, organize guests into categories, and keep every list up to date in one place."
    },
    {
      icon: "map-pin",
      title: "Venues & suppliers",
      body: "Compare venues, book suppliers, and manage every vendor relationship from booking to event day."
    },
    {
      icon: "banknotes",
      title: "Payments & terms",
      body: "Set payment terms, log payments, and stay on top of what's due so nothing slips through the cracks."
    }
  ].freeze

  def view_template
    div(class: "min-h-screen flex flex-col bg-background") do
      render_nav
      render_hero
      render_features
      render_footer
    end
  end

  private

  def render_nav
    header(class: "border-b border-border") do
      div(class: "max-w-5xl mx-auto w-full px-4 h-16 flex items-center justify-between") do
        render_logo
        div(class: "flex items-center gap-2") do
          if current_user.present?
            Link(href: account_session_path, variant: :primary, size: :sm) { "Open App" }
          else
            Link(href: new_user_session_path, variant: :ghost, size: :sm) { "Sign In" }
            Link(href: new_user_registration_path, variant: :primary, size: :sm) { "Get Started" }
          end
        end
      end
    end
  end

  def render_hero
    section(class: "flex-1 flex items-center") do
      div(class: "max-w-3xl mx-auto w-full px-4 py-20 text-center") do
        Heading(level: 1, class: "text-4xl sm:text-5xl font-bold tracking-tight mb-4") do
          "Plan unforgettable weddings, effortlessly"
        end
        Text(class: "text-lg text-muted-foreground mb-8") do
          "With wedclub, wedding planners get one home for guests, venues, suppliers, and payments \n
          So you can focus on the celebration, not the spreadsheets."
        end
        div(class: "flex items-center justify-center gap-3") do
          if current_user.present?
            Link(href: account_session_path, variant: :primary, size: :lg) { "Go to your account" }
          else
            Link(href: new_user_registration_path, variant: :primary, size: :lg) { "Get started for free" }
            Link(href: new_user_session_path, variant: :outline, size: :lg) { "Sign In" }
          end
        end
      end
    end
  end

  def render_features
    section(class: "border-t border-border bg-card/30") do
      div(class: "max-w-5xl mx-auto w-full px-4 py-16") do
        div(class: "grid gap-6 sm:grid-cols-3") do
          FEATURES.each do |feature|
            div(class: "bg-card border border-border rounded-lg p-6") do
              div(class: "h-10 w-10 rounded-lg bg-primary/10 text-primary flex items-center justify-center mb-4") do
                heroicon feature[:icon], variant: :outline, options: { class: "size-5" }
              end
              Heading(level: 3, class: "text-lg mb-2") { feature[:title] }
              Text(class: "text-sm text-muted-foreground") { feature[:body] }
            end
          end
        end
      end
    end
  end

  def render_footer
    footer(class: "border-t border-border") do
      div(class: "max-w-5xl mx-auto w-full px-4 py-8 flex items-center justify-between") do
        Text(class: "text-sm text-muted-foreground") { "© #{Date.current.year} wedclub" }
        Link(href: new_user_session_path, variant: :ghost, size: :sm) { "Sign In" } unless current_user.present?
      end
    end
  end

  def render_logo
    a(href: root_path, class: "inline-flex items-center gap-2 text-foreground no-underline") do
      div(class: "h-8 w-8 rounded-full bg-primary flex items-center justify-center text-primary-foreground font-bold") { "W" }
      span(class: "font-semibold text-lg") { "wedclub" }
    end
  end
end
