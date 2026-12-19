# frozen_string_literal: true

class Views::Rsvps::Search < Views::Base
  def self.results_dom_id = "rsvp-search-results"

  def initialize(event:, search:, alert: nil)
    @event = event
    @alert = alert
    @search = search
  end

  def view_template
    div(class: "space-y-4") do
      div(class: "space-y-1 text-center") do
        Heading(level: 2, class: "text-xl font-semibold") { "RSVP" }
        Text(class: "text-muted-foreground") { "Find your name to let us know if you can make it." }
      end
      render_search
      turbo_frame_tag(self.class.results_dom_id, aria: { live: "polite" }) { render_results }
    end
  end

  private

  def render_search
    form(
      action: rsvp_path(@event.rsvp_page.slug),
      method: "get",
      role:   "search",
      data:   {
        controller:                               "ruby-ui--data-table-search",
        "ruby-ui--data-table-search-delay-value": 300,
        action:                                   "input->ruby-ui--data-table-search#submit",
        turbo_frame:                              self.class.results_dom_id
      }
    ) do
      div(class: "flex gap-2") do
        Input(
          type:         :search,
          id:           "rsvp-guest-search",
          name:         "q",
          value:        @search.query,
          placeholder:  "Enter your first and last name",
          autocomplete: "off",
          aria:         { label: "Search for your name" }
        )
        Button(type: :submit, variant: :primary) { "Search" }
      end
    end
  end

  def render_results
    return message(@alert) if @alert
    return if @search.query.blank?

    if !@search.searched?
      message("Enter at least #{Guests::RsvpSearch::MINIMUM_QUERY_LENGTH} letters of your name.")
    elsif @search.guests.empty?
      message("We couldn't find that name. Try the name on your invitation, or ask the couple for help.")
    else
      render_guests
    end
  end

  def render_guests
    ul(class: "divide-y divide-border rounded-md border border-border") do
      @search.guests.each do |guest|
        li do
          a(
            href: edit_rsvp_guest_path(@event.rsvp_page.slug, guest.rsvp_token),
            class: "flex items-center justify-between gap-3 px-4 py-3 no-underline hover:bg-accent",
            data: { turbo_frame: Views::Rsvps::Panel.dom_id, turbo_prefetch: "false" }
          ) do
            span(class: "min-w-0 break-words") do
              span(class: "block font-medium", data: { guest_name: "" }) { guest.full_name }
              span(class: "block text-sm text-muted-foreground") { guest.reserved_seats_label }
              if (group_name = @search.group_name_for(guest))
                span(class: "block text-sm text-muted-foreground") { group_name }
              end
            end
            heroicon "chevron-right", variant: :outline, options: { class: "size-4 shrink-0 text-muted-foreground" }
          end
        end
      end
    end
    message("Don't see your name? Keep typing to narrow it down.", class: "mt-3") if @search.more?
  end

  def message(text, **attributes)
    p(class: [ "text-center text-sm text-muted-foreground", attributes[:class] ]) { text }
  end
end
