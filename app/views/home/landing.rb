# frozen_string_literal: true

class Views::Home::Landing < Views::Base
  TITLE = "Free Wedding Planner App Philippines | wedclub"
  DESCRIPTION = "Plan your wedding for free with wedclub: budget planner, guest list and RSVP tracker, " \
                "checklist, venues, suppliers and payment reminders in one app for Filipino weddings."

  FAQS = [
    FeaturePage::Faq.new(
      question: "Is wedclub really free?",
      answer: "Yes. You can sign up and plan your whole wedding on wedclub without paying anything, and there is no credit card required."
    ),
    FeaturePage::Faq.new(
      question: "Who is wedclub for?",
      answer: "Couples planning their own wedding and wedding planners or coordinators managing weddings for their clients. You can invite collaborators so everyone works from the same plan."
    ),
    FeaturePage::Faq.new(
      question: "Does it work for weddings in the Philippines?",
      answer: "wedclub is built in and for the Philippines: budgets are in pesos, times default to Philippine time, and it handles separate church and reception venues out of the box."
    ),
    FeaturePage::Faq.new(
      question: "What can I plan with wedclub?",
      answer: "Your budget, guest list and RSVPs, checklists, ceremony and reception venues, suppliers with their contracts and packages, and every payment schedule, with reminders before payments are due."
    )
  ].freeze

  def view_template
    div(class: "min-h-screen flex flex-col bg-background") do
      render Views::Shared::PublicHeader.new
      render_hero
      render_features
      render_free_forever
      render Views::Shared::PublicFaq.new(faqs: FAQS)
      render Views::Shared::PublicFooter.new
    end
  end

  private

  def render_hero
    section(class: "flex-1 flex items-center") do
      div(class: "max-w-3xl mx-auto w-full px-4 py-20 text-center") do
        Heading(level: 1, class: "text-4xl sm:text-5xl font-bold tracking-tight mb-4") do
          "The free wedding planner for Filipino weddings"
        end
        Text(class: "text-lg text-muted-foreground mb-8") do
          "wedclub gives couples and wedding planners one home for the budget, guest list, checklist, venues, " \
            "suppliers and payments. So you can focus on the celebration, not the spreadsheets."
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

  def render_free_forever
    section(class: "border-t border-border") do
      div(class: "max-w-3xl mx-auto w-full px-4 py-16 text-center") do
        Heading(level: 2, class: "text-2xl font-semibold mb-3") { "Free to use, no catch" }
        Text(class: "text-muted-foreground") do
          "No subscription, no credit card, no limit on guests or suppliers. Invite your partner, family or " \
            "coordinator and plan together at no cost."
        end
      end
    end
  end
end
