# frozen_string_literal: true

class RsvpsController < ApplicationController
  include RsvpScoped

  RATE_LIMITED_ALERT = "Too many searches. Please wait a minute and try again."

  rate_limit to: 120, within: 1.minute, by: -> { rate_limit_key }, only: :show,
             if: -> { params[:q].present? }, with: -> { respond_with_rate_limited }

  def show
    render show_view(search_view(query: params[:q]))
  end

  private

  def respond_with_rate_limited
    render show_view(search_view(alert: RATE_LIMITED_ALERT)), status: :too_many_requests
  end

  def rsvp_slug = params[:slug]
end
