# frozen_string_literal: true

class Views::Home::Landing < Views::Base
  TITLE = "Wedding Planner App | #{Wedclub::APP_NAME}"
  DESCRIPTION = "Plan your wedding for free with #{Wedclub::APP_NAME}: budget planner, guest list and RSVP tracker, " \
                "checklist, venues, suppliers and payment reminders in one app."

  FAQS = [
    FeaturePage::Faq.new(
      question: "Is #{Wedclub::APP_NAME} free?",
      answer: "Yes. The couple behind #{Wedclub::APP_NAME} is keeping it free to use until our own wedding day, as a token to every couple planning theirs."
    ),
    FeaturePage::Faq.new(
      question: "Who is #{Wedclub::APP_NAME} for?",
      answer: "Couples planning their own wedding and wedding planners or coordinators managing weddings for their clients. You can invite collaborators so everyone works from the same plan."
    ),
    FeaturePage::Faq.new(
      question: "Does it work for weddings in the Philippines?",
      answer: "#{Wedclub::APP_NAME} is built in and for the Philippines: budgets are in pesos, times default to Philippine time, and it handles separate church and reception venues out of the box."
    ),
    FeaturePage::Faq.new(
      question: "What can I plan with #{Wedclub::APP_NAME}?",
      answer: "Your budget, guest list, checklists, ceremony and reception venues, suppliers with their contracts and packages, and every payment schedule, with reminders before payments are due."
    )
  ].freeze

  def view_template
    div(class: "min-h-screen flex flex-col bg-background") do
      render Views::Shared::PublicHeader.new
      render_hero
      render_features
      render_early_access
      render Views::Shared::PublicFaq.new(faqs: FAQS)
      render Views::Shared::PublicFooter.new
    end
  end

  private

  def render_hero
    section(class: "flex-1 flex items-center") do
      div(class: "max-w-3xl mx-auto w-full px-4 py-20 text-center") do
        Heading(level: 1, class: "text-4xl sm:text-5xl font-bold tracking-tight mb-4") do
          "Plan unforgettable weddings, effortlessly"
        end
        Text(class: "text-lg text-muted-foreground mb-8") do
          plain "With #{Wedclub::APP_NAME}, couples and wedding planners get one home for budget, guest list, checklist, venues, suppliers, and payments."
          br
          plain "So you can focus on the celebration, not the spreadsheets."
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
        Heading(level: 2, class: "text-2xl font-semibold text-center mb-8") { "Everything you need to plan a wedding" }
        div(class: "grid gap-6 sm:grid-cols-2 lg:grid-cols-3") do
          FeaturePage.all.each { |feature_page| render_feature_card(feature_page) }
        end
      end
    end
  end

  def render_feature_card(feature_page)
    a(href: feature_page.path, class: "block bg-card border border-border rounded-lg p-6 no-underline text-foreground hover:border-primary transition-colors") do
      div(class: "h-10 w-10 rounded-lg bg-primary/10 text-primary flex items-center justify-center mb-4") do
        heroicon feature_page.icon, variant: :outline, options: { class: "size-5" }
      end
      Heading(level: 3, class: "text-lg mb-2") { feature_page.name }
      Text(class: "text-sm text-muted-foreground") { feature_page.summary }
    end
  end

  def render_early_access
    section(class: "border-t border-border") do
      div(class: "max-w-3xl mx-auto w-full px-4 py-16 text-center") do
        Heading(level: 2, class: "text-2xl font-semibold mb-3") { "Free until our wedding day" }
        Text(class: "text-muted-foreground") do
          "We are getting married too, so until our own wedding day, #{Wedclub::APP_NAME} is free to use as a token to couples " \
            "everywhere. Invite your partner, family or coordinator and plan together."
        end
      end
    end
  end
end
