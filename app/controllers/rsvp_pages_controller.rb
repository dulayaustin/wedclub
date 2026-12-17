# frozen_string_literal: true

class RsvpPagesController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :require_full_access

  def show
    render Views::RsvpPages::Show.new(form: form_view(current_event))
  end

  def update
    if current_event.update(rsvp_page_params)
      respond_with_updated(current_event)
    else
      respond_with_form_error(current_event, alert: "Could not update RSVP settings.")
    end
  end

  private

  def respond_with_updated(event)
    notice = "RSVP settings updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ replace_view(Views::RsvpPages::Form.dom_id, form_view(event)), toast_stream(notice) ]
      end
      format.html { redirect_to rsvp_page_path, notice: notice }
    end
  end

  def respond_with_form_error(event, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::RsvpPages::Form.dom_id, form_view(event)),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html do
        flash.now[:alert] = alert
        render Views::RsvpPages::Show.new(form: form_view(event)), status: :unprocessable_content
      end
    end
  end

  def form_view(event)
    Views::RsvpPages::Form.new(event: event, base_url: canonical_base_url)
  end

  def rsvp_page_params
    params.expect(event: [ :rsvp_enabled, :rsvp_slug ])
  end
end
