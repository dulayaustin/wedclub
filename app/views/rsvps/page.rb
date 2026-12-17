# frozen_string_literal: true

class Views::Rsvps::Page < Views::Base
  def view_template(&)
    div(class: "min-h-screen flex flex-col bg-background") do
      div(class: "flex-1 max-w-2xl mx-auto w-full px-4 py-10 sm:py-16 space-y-8", &)
      footer(class: "border-t border-border py-6") do
        a(href: root_path, class: "flex items-center justify-center gap-2 text-sm text-muted-foreground no-underline hover:text-foreground") do
          render Components::Logo.new(class_name: "size-5")
          plain "Planned with Wedclub"
        end
      end
    end
  end
end
