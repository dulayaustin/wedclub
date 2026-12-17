# frozen_string_literal: true

class RsvpsController < ApplicationController
  include RsvpScoped

  RATE_LIMITED_ALERT = "Too many searches. Please wait a minute and try again."

  rate_limit to: 120, within: 1.minute, by: -> { rate_limit_key }, only: :show,
             if: -> { params[:q].present? }, with: -> { respond_with_rate_limited }

  def show
    search = Guests::RsvpSearch.new(event: @event, query: params[:q]).call
    render show_view(Views::Rsvps::Search.new(event: @event, search: search))
  end

  private

  def respond_with_rate_limited
    search = Guests::RsvpSearch.new(event: @event, query: nil).call
    render show_view(Views::Rsvps::Search.new(event: @event, search: search, alert: RATE_LIMITED_ALERT)), status: :too_many_requests
  end

  def rsvp_slug = params[:slug]
end
