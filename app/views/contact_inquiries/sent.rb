# frozen_string_literal: true

class Views::ContactInquiries::Sent < Views::Base
  def view_template
    div(id: Views::ContactInquiries::Form.dom_id, class: "flex flex-col items-center text-center gap-3 py-10") do
      div(class: "h-12 w-12 rounded-full bg-primary/10 text-primary flex items-center justify-center") do
        heroicon "check", variant: :outline, options: { class: "size-6" }
      end
      Heading(level: 2, class: "text-xl font-semibold") { "Message sent" }
      Text(class: "text-muted-foreground") { "Thanks for reaching out. We will get back to you by email soon." }
      Link(href: root_path, variant: :outline, class: "mt-2") { "Back to home" }
    end
  end
end
