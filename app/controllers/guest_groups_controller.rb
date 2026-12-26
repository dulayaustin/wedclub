class GuestGroupsController < ApplicationController
  include GuestGroupRsvpSummaries

  before_action :require_account
  before_action :require_event
  before_action :require_full_access
  before_action :set_guest_group, only: [ :edit, :update, :destroy ]
  before_action :require_turbo_frame, only: [ :new, :edit ]

  def new
    render_sheet_panel(frame_id: Views::GuestGroups::Form.frame_id(GuestGroup.new), content: form_view(GuestGroup.new))
  end

  def edit
    render_sheet_panel(frame_id: Views::GuestGroups::Form.frame_id(@guest_group), content: form_view(@guest_group))
  end

  def create
    @guest_group = current_event.guest_groups.new(guest_group_params)

    if @guest_group.save
      respond_with_created(@guest_group)
    else
      respond_with_form_error(@guest_group, alert: "Could not add group.")
    end
  end

  def update
    if @guest_group.update(guest_group_params)
      respond_with_updated(@guest_group)
    else
      respond_with_form_error(@guest_group, alert: "Could not update group.")
    end
  end

  def destroy
    @guest_group.destroy
    respond_with_destroyed
  end

  private

  def set_guest_group
    @guest_group = current_event.guest_groups.find_by(id: params[:id])
    return if @guest_group

    respond_to do |format|
      format.turbo_stream { head :not_found }
      format.html { redirect_to guests_path, alert: "Group not found." }
    end
  end

  def sheet_frame_fallback_path = guests_path

  def respond_with_created(guest_group)
    notice = "Group added."

    respond_to do |format|
      format.turbo_stream do
        streams = [ append_all_view(Views::Guests::Index.fully_loaded_table_selector, Views::GuestGroups::Section.new(guest_group: guest_group)) ]
        if current_event.guest_groups.one?
          streams << append_view(
            Views::Guests::Index.table_body_dom_id,
            Views::GuestGroups::PlaceholderRow.new(message: Views::Guests::Index::UNGROUPED_MESSAGE)
          )
        end
        streams << toast_stream(notice)
        render turbo_stream: streams
      end
      format.html { redirect_to guests_path, notice: notice }
    end
  end

  def respond_with_updated(guest_group)
    notice = "Group updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::GuestGroups::Legend.dom_id(guest_group), Views::GuestGroups::Legend.new(guest_group: guest_group, rsvp_tally: rsvp_tallies[guest_group.id])),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to guests_path, notice: notice }
    end
  end

  def respond_with_destroyed
    notice = "Group deleted."

    respond_to do |format|
      format.turbo_stream do
        flash[:notice] = notice
        render turbo_stream: turbo_stream.refresh(request_id: nil)
      end
      format.html { redirect_to guests_path, notice: notice }
    end
  end

  def respond_with_form_error(guest_group, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::GuestGroups::Form.dom_id(guest_group), form_view(guest_group)),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to guests_path, alert: alert }
    end
  end

  def form_view(guest_group)
    Views::GuestGroups::Form.new(
      guest_group: guest_group,
      sheet_mode: true,
      form_id: Views::GuestGroups::Form.dom_id(guest_group)
    )
  end

  def guest_group_params
    params.expect(guest_group: [ :name ])
  end
end
