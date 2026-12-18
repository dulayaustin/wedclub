# frozen_string_literal: true

module RsvpScoped
  extend ActiveSupport::Concern

  include PublicSurface

  included do
    skip_before_action :authenticate_user!
    before_action :set_rsvp_event
  end

  private

  def open_to_every_browser? = true

  def set_rsvp_event
    rsvp_page = RsvpPage.open.includes(event: :account).find_by(slug: rsvp_slug)
    @event = rsvp_page.event if rsvp_page&.accepting_replies?
    return respond_with_unavailable unless @event

    set_private_page_meta(title: "RSVP | #{@event.title}")
  end

  def respond_with_unavailable
    respond_to do |format|
      format.turbo_stream do
        panel = Views::Rsvps::Panel.new(content: Views::Rsvps::UnavailableMessage.new)
        render turbo_stream: replace_view(Views::Rsvps::Panel.dom_id, panel), status: :not_found
      end
      format.html { render Views::Rsvps::Unavailable.new, status: :not_found }
    end
  end

  def show_view(content)
    Views::Rsvps::Show.new(event: @event, venues: rsvp_venues, content: content)
  end

  def search_view(query: nil, alert: nil)
    search = Guests::RsvpSearch.new(event: @event, query: query).call
    Views::Rsvps::Search.new(event: @event, search: search, alert: alert)
  end

  def rsvp_venues
    @event.event_venues.status_booked.includes(:address).order(:role)
  end

  def rate_limit_key = "#{request.remote_ip}:#{@event.id}"
end
