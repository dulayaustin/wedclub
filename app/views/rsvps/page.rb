# frozen_string_literal: true

class Views::Rsvps::Page < Views::Base
  def view_template(&)
    div(class: "min-h-screen flex flex-col bg-background") do
      header(class: "pt-10 sm:pt-16 px-4 flex justify-center") do
        a(href: root_path, class: "inline-flex items-center gap-2 text-foreground no-underline") do
          render Components::Logo.new(class_name: "size-10")
          span(class: "font-semibold text-lg") { Wedclub::APP_NAME }
        end
      end
      div(class: "flex-1 max-w-2xl mx-auto w-full px-4 pt-6 sm:pt-8 pb-10 sm:pb-16 space-y-8", &)
      footer(class: "border-t border-border py-6") do
        a(href: root_path, class: "flex items-center justify-center gap-2 text-sm text-muted-foreground no-underline hover:text-foreground") do
          render Components::Logo.new(class_name: "size-5")
          plain "Planned with #{Wedclub::APP_NAME}"
        end
      end
    end
  end
end
