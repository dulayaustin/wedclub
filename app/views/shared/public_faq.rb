# frozen_string_literal: true

class Views::Shared::PublicFaq < Views::Base
  def initialize(faqs:)
    @faqs = faqs
  end

  def view_template
    section(class: "border-t border-border") do
      div(class: "max-w-3xl mx-auto w-full px-4 py-16") do
        Heading(level: 2, class: "text-2xl font-semibold mb-8") { "Frequently asked questions" }
        dl(class: "flex flex-col gap-6") do
          @faqs.each do |faq|
            div do
              dt(class: "font-medium mb-1") { faq.question }
              dd(class: "text-muted-foreground") { faq.answer }
            end
          end
        end
      end
    end
  end
end
