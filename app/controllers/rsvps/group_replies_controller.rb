# frozen_string_literal: true

class Rsvps::GroupRepliesController < ApplicationController
  include RsvpScoped

  RATE_LIMITED_ALERT = "Too many replies sent. Please try again in a few minutes."
  EXPIRED_ALERT = "This form has expired. Please search for your name again to send your RSVP."
  ALREADY_REPLIED_ALERT = "We already have your group's RSVP."

  before_action :set_leader
  before_action :require_pending_group

  rate_limit to: 30, within: 10.minutes, by: -> { rate_limit_key }, only: :update, with: -> { respond_with_rate_limited }

  def update
    reply = GroupRsvpReply.new(leader: @leader, **group_reply_params)

    if reply.save
      respond_with_updated(reply)
    elsif reply.already_replied?
      respond_with_already_replied
    else
      respond_with_form_error(reply, alert: "Could not send your RSVP.")
    end
  end

  private

  def set_leader
    @leader = @event.invited_guests.find_by_rsvp_token(params[:token])
    redirect_to rsvp_path(rsvp_slug), alert: EXPIRED_ALERT, status: :see_other unless @leader
  end

  def require_pending_group
    return if GroupRsvpReply.offered_to?(@leader)

    redirect_to edit_rsvp_guest_path(rsvp_slug, params[:token]), status: :see_other
  end

  def respond_with_updated(reply)
    notice = "Your group's RSVP has been sent."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::Rsvps::Panel.dom_id, Views::Rsvps::Panel.new(content: Views::Rsvps::GroupSent.new(reply: reply))),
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
          replace_view(Views::Rsvps::GroupForm.dom_id, group_form_view(reply)),
          toast_stream(alert, variant: :error)
        ], status: status
      end
      format.html do
        flash.now[:alert] = alert
        render show_view(group_form_view(reply)), status: status
      end
    end
  end

  def respond_with_already_replied
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::Rsvps::Panel.dom_id, Views::Rsvps::Panel.new(content: Views::Rsvps::AlreadyReplied.new(guest: @leader))),
          toast_stream(ALREADY_REPLIED_ALERT, variant: :error)
        ], status: :conflict
      end
      format.html { render show_view(Views::Rsvps::AlreadyReplied.new(guest: @leader)), status: :conflict }
    end
  end

  def respond_with_rate_limited
    respond_with_form_error(GroupRsvpReply.new(leader: @leader, **group_reply_params), alert: RATE_LIMITED_ALERT, status: :too_many_requests)
  end

  def group_form_view(reply)
    Views::Rsvps::GroupForm.new(event: @event, reply: reply)
  end

  def rsvp_slug = params[:rsvp_slug]

  def group_reply_params
    permitted = params.expect(
      rsvp_group_reply: [ :email, members: [ [ :guest_id, :rsvp_status, :plus_one_answer, :plus_one_first_name, :plus_one_last_name ] ] ]
    ).to_h.deep_symbolize_keys
    members = permitted[:members]
    { email: permitted[:email], member_answers: members.is_a?(Hash) ? members.values : Array(members) }
  end
end
