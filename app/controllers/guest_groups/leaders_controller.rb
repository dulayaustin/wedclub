class GuestGroups::LeadersController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :require_full_access
  before_action :set_guest_group
  before_action :require_turbo_frame, only: [ :edit ]

  def edit
    render_sheet_panel(
      frame_id: Views::GuestGroups::LeaderForm.frame_id(@guest_group),
      content:  leader_form_view(@guest_group)
    )
  end

  def update
    previous_leader = @guest_group.leader

    if @guest_group.update(leader_params)
      respond_with_updated(@guest_group, previous_leader)
    else
      respond_with_form_error(@guest_group, alert: "Could not assign group leader.")
    end
  end

  private

  def set_guest_group
    @guest_group = current_event.guest_groups.find_by(id: params[:guest_group_id])
    return if @guest_group

    respond_to do |format|
      format.turbo_stream { head :not_found }
      format.html { redirect_to guests_path, alert: "Group not found." }
    end
  end

  def sheet_frame_fallback_path = guests_path

  def respond_with_updated(guest_group, previous_leader)
    notice = guest_group.leader ? "#{guest_group.leader.full_name} is now the leader of #{guest_group.name}." : "Leader removed from #{guest_group.name}."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ *leader_marker_streams([ previous_leader, guest_group.leader ]), toast_stream(notice) ]
      end
      format.html { redirect_to guests_path, notice: notice }
    end
  end

  def respond_with_form_error(guest_group, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::GuestGroups::LeaderForm.dom_id(guest_group), leader_form_view(guest_group)),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to guests_path, alert: alert }
    end
  end

  def leader_marker_streams(guests)
    guests.compact.uniq.map do |guest|
      replace_view(Views::Guests::LeaderMarker.dom_id(guest), Views::Guests::LeaderMarker.new(guest: guest.reload))
    end
  end

  def leader_form_view(guest_group)
    Views::GuestGroups::LeaderForm.new(
      guest_group: guest_group,
      members:     guest_group.members.order(:first_name, :last_name, :id).to_a
    )
  end

  def leader_params
    params.expect(guest_group: [ :leader_id ])
  end
end
