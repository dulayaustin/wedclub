# frozen_string_literal: true

module RsvpScoped
  extend ActiveSupport::Concern

  include PublicSurface

  included do
    skip_before_action :authenticate_user!
    before_action :set_rsvp_event
  end

  private

  def set_rsvp_event
    @event = Event.find_by_open_rsvp_slug(rsvp_slug)
    return render(Views::Rsvps::Unavailable.new, status: :not_found) unless @event

    set_private_page_meta(title: "RSVP | #{@event.title}")
  end

  def show_view(content)
    Views::Rsvps::Show.new(event: @event, venues: rsvp_venues, content: content)
  end

  def rsvp_venues
    @event.event_venues.not_status_cancelled.includes(:address).order(:role)
  end

  def rate_limit_key = "#{request.remote_ip}:#{rsvp_slug}"
end
