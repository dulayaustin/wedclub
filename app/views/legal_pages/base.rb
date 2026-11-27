# frozen_string_literal: true

class Views::LegalPages::Base < Views::Base
  EFFECTIVE_ON = Date.new(2026, 10, 9)
  PRIVACY_EMAIL = "privacy@wedclub.ph"
  SUPPORT_EMAIL = "support@wedclub.ph"

  def view_template
    div(class: "min-h-screen flex flex-col bg-background") do
      render Views::Shared::PublicHeader.new
      article(class: "max-w-3xl mx-auto w-full px-4 py-12 sm:py-16 flex-1") do
        Heading(level: 1, class: "text-3xl sm:text-4xl font-bold tracking-tight mb-2") { heading }
        Text(class: "text-sm text-muted-foreground mb-10") { "Effective #{effective_on.strftime('%B %-d, %Y')}" }
        div(class: "flex flex-col gap-10") { render_document }
      end
      render Views::Shared::PublicFooter.new
    end
  end

  private

  def effective_on
    EFFECTIVE_ON
  end

  def legal_section(title, &)
    section(id: title.parameterize, class: "flex flex-col gap-3 scroll-mt-8") do
      Heading(level: 2, class: "text-xl font-semibold") { title }
      yield
    end
  end

  def legal_subsection(title, &)
    div(class: "flex flex-col gap-2") do
      Heading(level: 3, class: "text-base font-semibold") { title }
      yield
    end
  end

  def paragraph(&)
    p(class: "text-muted-foreground leading-relaxed", &)
  end

  def bullet_list(items)
    ul(class: "list-disc pl-6 flex flex-col gap-1.5 text-muted-foreground leading-relaxed") do
      items.each { |item| li { item } }
    end
  end

  def term_list(terms)
    dl(class: "flex flex-col gap-3") do
      terms.each do |term, definition|
        div do
          dt(class: "font-medium") { term }
          dd(class: "text-muted-foreground leading-relaxed") { definition }
        end
      end
    end
  end

  def email_link(address)
    a(href: "mailto:#{address}", class: "text-foreground underline underline-offset-4 hover:text-primary") { address }
  end

  def page_link(text, href)
    a(href: href, class: "text-foreground underline underline-offset-4 hover:text-primary") { text }
  end
end
