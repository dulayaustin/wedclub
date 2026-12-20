# frozen_string_literal: true

class Rsvps::GuestsController < ApplicationController
  include RsvpScoped

  RATE_LIMITED_ALERT = "Too many replies sent. Please try again in a few minutes."
  EXPIRED_ALERT = "This form has expired. Please search for your name again to send your RSVP."
  ALREADY_REPLIED_ALERT = "We already have your RSVP."

  before_action :set_guest
  before_action :require_no_reply, only: :update

  rate_limit to: 30, within: 10.minutes, by: -> { rate_limit_key }, only: :update, with: -> { respond_with_rate_limited }

  def edit
    render show_view(edit_view)
  end

  def update
    reply = RsvpReply.new(guest: @guest, **reply_params)

    if reply.save
      respond_with_updated(reply)
    elsif reply.already_replied?
      respond_with_already_replied
    else
      respond_with_form_error(reply, alert: "Could not send your RSVP.")
    end
  end

  private

  def set_guest
    @guest = @event.invited_guests.find_by_rsvp_token(params[:token])
    respond_with_expired unless @guest
  end

  def require_no_reply
    respond_with_already_replied if @guest.replied?
  end

  def respond_with_expired
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::Rsvps::Panel.dom_id, Views::Rsvps::Panel.new(content: search_view(alert: EXPIRED_ALERT))),
          toast_stream(EXPIRED_ALERT, variant: :error)
        ], status: :not_found
      end
      format.html do
        if turbo_frame_request?
          render show_view(search_view(alert: EXPIRED_ALERT)), status: :not_found
        else
          redirect_to rsvp_path(rsvp_slug), alert: EXPIRED_ALERT
        end
      end
    end
  end

  def respond_with_updated(reply)
    notice = "Your RSVP has been sent."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::Rsvps::Panel.dom_id, Views::Rsvps::Panel.new(content: Views::Rsvps::Sent.new(reply: reply))),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to rsvp_path(rsvp_slug), notice: notice }
    end
  end

  def respond_with_form_error(reply, alert:, status: :unprocessable_content)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::Rsvps::Form.dom_id, form_view(reply)),
          toast_stream(alert, variant: :error)
        ], status: status
      end
      format.html do
        flash.now[:alert] = alert
        render show_view(form_view(reply)), status: status
      end
    end
  end

  def respond_with_already_replied
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::Rsvps::Panel.dom_id, Views::Rsvps::Panel.new(content: already_replied_view)),
          toast_stream(ALREADY_REPLIED_ALERT, variant: :error)
        ], status: :conflict
      end
      format.html { render show_view(already_replied_view), status: :conflict }
    end
  end

  def respond_with_rate_limited
    respond_with_form_error(RsvpReply.new(guest: @guest, **reply_params), alert: RATE_LIMITED_ALERT, status: :too_many_requests)
  end

  def edit_view
    return Views::Rsvps::GroupForm.new(event: @event, reply: GroupRsvpReply.new(leader: @guest)) if GroupRsvpReply.offered_to?(@guest)

    @guest.replied? ? already_replied_view : form_view(RsvpReply.new(guest: @guest))
  end

  def already_replied_view
    Views::Rsvps::AlreadyReplied.new(guest: @guest)
  end

  def form_view(reply)
    Views::Rsvps::Form.new(event: @event, reply: reply)
  end

  def rsvp_slug = params[:rsvp_slug]

  def reply_params
    params.expect(rsvp_reply: [ :rsvp_status, :email, :plus_one_answer, :plus_one_first_name, :plus_one_last_name ])
          .to_h.symbolize_keys
  end
end
