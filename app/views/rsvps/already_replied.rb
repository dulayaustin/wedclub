# frozen_string_literal: true

class Views::Rsvps::AlreadyReplied < Views::Base
  def initialize(event:, guest:)
    @event = event
    @guest = guest
  end

  def view_template
    div(class: "flex flex-col items-center gap-3 py-6 text-center") do
      div(class: "flex h-12 w-12 items-center justify-center rounded-full bg-primary/10 text-primary") do
        heroicon "check", variant: :outline, options: { class: "size-6" }
      end
      Heading(level: 2, class: "text-xl font-semibold break-words") { "Thank you, #{@guest.first_name}!" }
      Text(class: "text-muted-foreground") { "We already have your RSVP. If your plans change, please let the couple know directly." }
      Link(href: rsvp_path(@event.rsvp_page.slug), variant: :outline, class: "mt-2") { "Reply for another guest" }
    end
  end
end
