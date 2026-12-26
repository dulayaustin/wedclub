class GuestGroups::GuestsController < ApplicationController
  include GuestGroupRsvpSummaries

  MAXIMUM_SEARCH_RESULTS = 8

  before_action :require_account
  before_action :require_event
  before_action :require_full_access
  before_action :set_guest_group
  before_action :set_guest, only: [ :update ]
  before_action :require_turbo_frame, only: [ :index ]

  def index
    render_sheet_panel(
      frame_id: Views::GuestGroups::AddGuestPanel.frame_id(@guest_group),
      content:  add_guest_panel_view
    )
  end

  def update
    if @guest.update(guest_group: @guest_group)
      respond_with_added(@guest, @guest_group)
    else
      respond_with_add_error(alert: "Could not add guest to group.")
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

  def set_guest
    @guest = current_event.invited_guests.find_by(id: params[:id])
    return if @guest

    respond_to do |format|
      format.turbo_stream { head :not_found }
      format.html { redirect_to guests_path, alert: "Guest not found." }
    end
  end

  def sheet_frame_fallback_path = guests_path

  def respond_with_added(guest, guest_group)
    notice = "#{guest.full_name} added to #{guest_group.name}."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.remove(Views::Guests::Row.dom_id(guest)),
          turbo_stream.remove(Views::Guests::Row.plus_one_dom_id(guest)),
          prepend_view(Views::GuestGroups::Section.body_dom_id(guest_group), Views::Guests::Row.new(guest: guest, reorderable: true)),
          *rsvp_summary_streams([ guest.guest_group_id_before_last_save, guest_group.id ]),
          update_view(Views::GuestGroups::AddGuestPanel.results_dom_id(guest_group), search_results_view),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to guests_path, notice: notice }
    end
  end

  def respond_with_add_error(alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: toast_stream(alert, variant: :error), status: :unprocessable_content
      end
      format.html { redirect_to guests_path, alert: alert }
    end
  end

  def add_guest_panel_view
    Views::GuestGroups::AddGuestPanel.new(
      guest_group:    @guest_group,
      search_query:   search_query,
      search_results: search_results_view,
      new_guest_form: new_guest_form_view
    )
  end

  def search_results_view
    Views::GuestGroups::GuestSearchResults.new(
      guest_group:  @guest_group,
      search_query: search_query,
      guests:       matching_guests
    )
  end

  def new_guest_form_view
    guest = Guest.new(guest_group: @guest_group)

    Views::Guests::Form.new(
      guest:        guest,
      categories:   current_event.guest_categories,
      guest_groups: current_event.guest_groups.order(:created_at, :id).to_a,
      sheet_mode:   true,
      form_id:      Views::Guests::Form.dom_id(guest),
      group_locked: true
    )
  end

  def matching_guests
    return [] if search_query.blank?

    current_event.invited_guests
      .where.not(id: @guest_group.guests.select(:id))
      .search_by_name_words(search_query)
      .includes(:guest_group)
      .order(:first_name, :last_name, :id)
      .limit(MAXIMUM_SEARCH_RESULTS)
      .to_a
  end

  def search_query
    @search_query ||= params[:q].to_s.squish
  end
end
