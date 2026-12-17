# frozen_string_literal: true

class RsvpPagesController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :require_full_access
  before_action :require_turbo_frame, only: :edit

  def edit
    render_sheet_panel(frame_id: Views::RsvpPages::Form.frame_id, content: form_view(current_event))
  end

  def update
    if current_event.update(rsvp_page_params)
      respond_with_updated(current_event)
    else
      respond_with_form_error(current_event, alert: "Could not update RSVP page.")
    end
  end

  private

  def respond_with_updated(event)
    notice = "RSVP page updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ replace_view(Views::RsvpPages::Form.dom_id, form_view(event)), toast_stream(notice) ]
      end
      format.html { redirect_to guests_path, notice: notice }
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
      format.html { redirect_to guests_path, alert: alert }
    end
  end

  def sheet_frame_fallback_path = guests_path

  def form_view(event)
    Views::RsvpPages::Form.new(event: event, base_url: canonical_base_url)
  end

  def rsvp_page_params
    params.expect(event: [ :rsvp_enabled, :rsvp_slug ])
  end
end
