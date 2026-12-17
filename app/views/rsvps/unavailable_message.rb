# frozen_string_literal: true

class Views::Rsvps::UnavailableMessage < Views::Base
  def view_template
    turbo_frame_tag(Views::Rsvps::Search.results_dom_id) do
      div(class: "space-y-3 py-16 text-center") do
        Heading(level: 1, class: "text-2xl font-semibold") { "This RSVP page isn't available" }
        Text(class: "text-muted-foreground") { "Please check the link on your invitation, or ask the couple for a new one." }
      end
    end
  end
end
