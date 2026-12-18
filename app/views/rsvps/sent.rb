# frozen_string_literal: true

class Views::Rsvps::Sent < Views::Base
  def initialize(event:, reply:)
    @event = event
    @reply = reply
  end

  def view_template
    div(class: "flex flex-col items-center gap-3 py-6 text-center") do
      div(class: "flex h-12 w-12 items-center justify-center rounded-full bg-primary/10 text-primary") do
        heroicon "check", variant: :outline, options: { class: "size-6" }
      end
      Heading(level: 2, class: "text-xl font-semibold break-words") { "Thank you, #{@reply.guest.first_name}!" }
      Text(class: "text-muted-foreground") { message }
      Link(href: rsvp_path(@event.rsvp_page.slug), variant: :outline, class: "mt-2") { "Reply for another guest" }
      Text(class: "text-sm text-muted-foreground") { "Plans changed? Search your name again to update your answer." }
    end
  end

  private

  def message
    return "We're sorry you can't make it. Thank you for letting us know." unless @reply.attending?
    return "We can't wait to celebrate with you and #{@reply.guest.plus_one_full_name}." if @reply.bringing_plus_one?

    "We can't wait to celebrate with you."
  end
end
