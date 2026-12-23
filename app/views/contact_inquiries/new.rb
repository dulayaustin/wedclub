# frozen_string_literal: true

class Views::ContactInquiries::New < Views::Base
  TITLE = "Contact Us | #{Wedclub::APP_NAME}"
  DESCRIPTION = "Get in touch with #{Wedclub::APP_NAME}. Couples, wedding suppliers, venues and coordinators can send us a message " \
                "about planning, partnerships or anything else."

  def initialize(contact_inquiry:)
    @contact_inquiry = contact_inquiry
  end

  def view_template
    div(class: "min-h-screen flex flex-col bg-background") do
      render Views::Shared::PublicHeader.new
      section(class: "flex-1") do
        div(class: "max-w-5xl mx-auto w-full px-4 py-12 sm:py-16 grid gap-10 lg:grid-cols-5") do
          render_introduction
          div(class: "lg:col-span-3 bg-card border border-border rounded-lg shadow-sm p-6 sm:p-8") do
            render Views::ContactInquiries::Form.new(contact_inquiry: @contact_inquiry)
          end
        end
      end
      render Views::Shared::PublicFooter.new
    end
  end

  private

  def render_introduction
    div(class: "lg:col-span-2 flex flex-col gap-6") do
      div do
        Heading(level: 1, class: "text-3xl sm:text-4xl font-bold tracking-tight mb-3") { "Contact us" }
        Text(class: "text-muted-foreground leading-relaxed") do
          "Whether you are planning your wedding or you are a supplier who wants to work with us, we would love to hear from you."
        end
      end
      audience_note("heart", "Couples", "Questions about planning your wedding with #{Wedclub::APP_NAME}, feedback, or help with your account.")
      audience_note("building-storefront", "Suppliers, venues and coordinators", "Partnership opportunities, collaborations and ways to do business with #{Wedclub::APP_NAME}.")
      Text(class: "text-sm text-muted-foreground") do
        plain "Prefer email? Write to "
        a(href: "mailto:#{ContactInquiryMailer::INBOX}", class: "text-foreground underline underline-offset-4 hover:text-primary") { ContactInquiryMailer::INBOX }
        plain "."
      end
    end
  end

  def audience_note(icon, title, description)
    div(class: "flex gap-3") do
      div(class: "h-10 w-10 shrink-0 rounded-lg bg-primary/10 text-primary flex items-center justify-center") do
        heroicon icon, variant: :outline, options: { class: "size-5" }
      end
      div do
        Heading(level: 2, class: "text-base font-semibold") { title }
        Text(class: "text-sm text-muted-foreground") { description }
      end
    end
  end
end
