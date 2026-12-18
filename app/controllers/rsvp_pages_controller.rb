# frozen_string_literal: true

class RsvpPagesController < ApplicationController
  TIME_LEAD_ATTRIBUTES = %i[ceremony_time_lead_minutes reception_time_lead_minutes].freeze

  before_action :require_account
  before_action :require_event
  before_action :require_full_access
  before_action :set_rsvp_page

  def show
    render show_view(@rsvp_page)
  end

  def update
    if @rsvp_page.update(rsvp_page_params)
      respond_with_updated(@rsvp_page)
    else
      respond_with_form_error(@rsvp_page, alert: "Could not update RSVP settings.")
    end
  end

  private

  def set_rsvp_page
    @rsvp_page = current_event.rsvp_page || current_event.build_rsvp_page
  end

  def respond_with_updated(rsvp_page)
    notice = "RSVP settings updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::RsvpPages::Form.dom_id, form_view(rsvp_page)),
          replace_view(Views::RsvpPages::ShareCard.dom_id, share_card_view(rsvp_page)),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to rsvp_page_path, notice: notice }
    end
  end

  def respond_with_form_error(rsvp_page, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::RsvpPages::Form.dom_id, form_view(rsvp_page)),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html do
        flash.now[:alert] = alert
        render show_view(rsvp_page), status: :unprocessable_content
      end
    end
  end

  def show_view(rsvp_page)
    Views::RsvpPages::Show.new(form: form_view(rsvp_page), share_card: share_card_view(rsvp_page))
  end

  def form_view(rsvp_page)
    Views::RsvpPages::Form.new(rsvp_page: rsvp_page)
  end

  def share_card_view(rsvp_page)
    Views::RsvpPages::ShareCard.new(rsvp_page: rsvp_page, base_url: canonical_base_url)
  end

  def rsvp_page_params
    permitted = params.expect(rsvp_page: [ :enabled, :closes_on, :collects_contact_details, :slug, *TIME_LEAD_ATTRIBUTES ])
    TIME_LEAD_ATTRIBUTES.each { |attribute| permitted.delete(attribute) if permitted[attribute].blank? }
    permitted
  end
end
