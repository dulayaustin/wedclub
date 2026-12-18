# frozen_string_literal: true

class Views::Rsvps::Show < Views::Base
  DATE_FORMAT = "%A, %B %-d, %Y"
  TIME_FORMAT = "%-l:%M %p"
  OVERNIGHT_END_FORMAT = "%B %-d, %-l:%M %p"

  def initialize(event:, venues:, content:)
    @event = event
    @venues = venues
    @content = content
  end

  def view_template
    render Views::Rsvps::Page.new do
      render_heading
      render_venues if @venues.any?
      div(class: "space-y-3") do
        section(class: "rounded-lg border border-border bg-card p-6 shadow-sm sm:p-8") do
          render Views::Rsvps::Panel.new(content: @content)
        end
        render_reply_by
      end
    end
  end

  private

  def render_heading
    header(class: "space-y-3 text-center") do
      p(class: "text-sm font-medium uppercase tracking-widest text-muted-foreground") { "You're invited" }
      Heading(level: 1, class: "text-3xl sm:text-5xl font-bold tracking-tight break-words") { @event.title }
      if @event.event_date
        p(class: "text-lg text-muted-foreground") { format_event_date(@event.event_date, zone: @event.time_zone, format: DATE_FORMAT) }
      end
    end
  end

  def render_reply_by
    closes_on = @event.rsvp_page.closes_on
    return unless closes_on

    p(class: "text-center text-sm text-muted-foreground") { "Please reply on or before #{closes_on.strftime(DATE_FORMAT)}" }
  end

  def render_venues
    div(class: "grid gap-4 sm:auto-cols-fr sm:grid-flow-col") do
      @venues.each { |venue| render_venue(venue) }
    end
  end

  def render_venue(venue)
    div(class: "rounded-lg border border-border bg-card p-5 space-y-3 min-w-0") do
      div do
        p(class: "text-sm font-medium text-muted-foreground") { venue.role.humanize }
        Heading(level: 2, class: "text-lg font-semibold break-words") { venue.name }
      end
      if venue.start_at
        venue_detail("calendar", format_event_date(shown_start_at(venue), zone: @event.time_zone, format: DATE_FORMAT))
        venue_detail("clock", time_range(venue))
      end
      venue_detail("map-pin", address(venue)) if address(venue).present?
    end
  end

  def venue_detail(icon, text)
    div(class: "flex gap-2 text-sm") do
      heroicon icon, variant: :outline, options: { class: "mt-0.5 size-4 shrink-0 text-muted-foreground" }
      span(class: "min-w-0 break-words") { text }
    end
  end

  def time_range(venue)
    start_label = format_event_datetime(shown_start_at(venue), zone: @event.time_zone, format: TIME_FORMAT)
    return start_label unless venue.end_at

    "#{start_label} – #{format_event_datetime(venue.end_at, zone: @event.time_zone, format: end_format(venue))}"
  end

  def end_format(venue)
    same_day = [ shown_start_at(venue), venue.end_at ].map { |time| time.in_time_zone(@event.time_zone).to_date }.uniq.one?
    same_day ? TIME_FORMAT : OVERNIGHT_END_FORMAT
  end

  def shown_start_at(venue) = @event.rsvp_page.shown_start_at(venue)

  def address(venue)
    return "" unless venue.address

    [ *venue.address.lines, venue.address.city_state_country ].compact_blank.join(", ")
  end
end
