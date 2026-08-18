class EventVenuesController < ApplicationController
  include TableSortable

  DEFAULT_SORT_COLUMN = "created_at"

  before_action :require_account
  before_action :require_event
  before_action :set_event_venue, only: [ :show, :edit, :update, :destroy ]
  before_action :require_turbo_frame, only: [ :new, :edit ]

  def index
    render Views::EventVenues::Index.new(
      event_venues: sorted_event_venues,
      sort:         event_venue_sort
    )
  end

  def new
    render_sheet_panel(
      frame_id: Views::EventVenues::Form.frame_id(EventVenue.new),
      content:  form_view(new_event_venue)
    )
  end

  def show
    render Views::EventVenues::Show.new(event_venue: @event_venue)
  end

  def edit
    render_sheet_panel(
      frame_id: Views::EventVenues::Form.frame_id(@event_venue),
      content:  form_view(@event_venue)
    )
  end

  def by_role
    venue = current_event.event_venues.find_by(role: params[:role])
    return redirect_to event_venue_path(venue) if venue

    render Views::EventVenues::NoDetails.new(role: params[:role])
  end

  def create
    result = EventVenues::Create.new(
      event:              current_event,
      event_venue_params: event_venue_params
    ).call

    if result.success?
      return redirect_to event_venue_path(result.event_venue) if scoped_to_show?

      respond_with_created(result.event_venue)
    else
      respond_with_form_error(result.event_venue, alert: "Could not add venue.")
    end
  end

  def update
    if @event_venue.update(event_venue_params)
      respond_with_updated(@event_venue)
    else
      respond_with_form_error(@event_venue, alert: "Could not update venue.")
    end
  end

  def destroy
    @event_venue.destroy
    respond_with_destroyed(@event_venue)
  end

  private

  def set_event_venue
    @event_venue = current_event.event_venues.find_by(id: params[:id])
    redirect_to index_path, alert: "Venue assignment not found." unless @event_venue
  end

  def new_event_venue
    current_event.event_venues.build(role: params[:role].presence_in(EventVenue.roles.keys))
  end

  def sheet_frame_fallback_path = index_path

  def respond_with_created(event_venue)
    notice = "Venue added."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.remove(Views::EventVenues::EmptyRow.dom_id),
          prepend_view(Views::EventVenues::Index.table_body_dom_id,
            Views::EventVenues::Row.new(event_venue: event_venue)),
          add_button_stream(current_event.event_venues.reload),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to index_path, notice: notice }
    end
  end

  def respond_with_updated(event_venue)
    notice = "Venue updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::EventVenues::Row.dom_id(event_venue),
            Views::EventVenues::Row.new(event_venue: event_venue)),
          replace_view(Views::EventVenues::ShowHeader.dom_id(event_venue),
            Views::EventVenues::ShowHeader.new(event_venue: event_venue)),
          replace_view(Views::EventVenues::ShowContent.dom_id(event_venue),
            Views::EventVenues::ShowContent.new(event_venue: event_venue)),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to index_path, notice: notice }
    end
  end

  def respond_with_destroyed(event_venue)
    remaining = sorted_event_venues
    notice = "Venue deleted."

    respond_to do |format|
      format.turbo_stream do
        streams = [ turbo_stream.remove(Views::EventVenues::Row.dom_id(event_venue)) ]
        if remaining.empty?
          streams << append_view(Views::EventVenues::Index.table_body_dom_id, Views::EventVenues::EmptyRow.new)
        end
        streams << add_button_stream(remaining)
        streams << toast_stream(notice)
        render turbo_stream: streams
      end
      format.html { redirect_to index_path, notice: notice }
    end
  end

  def respond_with_form_error(event_venue, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::EventVenues::Form.dom_id(event_venue), form_view(event_venue)),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to index_path, alert: alert }
    end
  end

  def index_path
    event_venues_path(event_venue_sort.to_query_params)
  end

  def event_venue_sort
    @event_venue_sort ||= resolve_sort(
      permitted:      sort_attributes.keys,
      default_column: DEFAULT_SORT_COLUMN,
      remember_as:    controller_name
    )
  end

  def sort_attributes
    {
      "created_at" => EventVenue.arel_table[:created_at],
      "role"       => EventVenue.arel_table[:role],
      "name"       => EventVenue.arel_table[:name],
      "status"     => EventVenue.arel_table[:status],
      "start_at"   => EventVenue.arel_table[:start_at],
      "end_at"     => EventVenue.arel_table[:end_at],
      "cost"       => EventVenue.arel_table[:actual_cost]
    }
  end

  def sorted_event_venues
    current_event.event_venues
      .preload(:address, :payment_terms)
      .order(sort_clause, id: :desc)
  end

  def sort_clause
    attribute = sort_attributes.fetch(event_venue_sort.column)
    ordering  = event_venue_sort.ascending? ? attribute.asc : attribute.desc

    ordering.nulls_last
  end

  def add_button_stream(event_venues)
    replace_view(
      Views::EventVenues::AddButton.dom_id,
      Views::EventVenues::AddButton.new(event_venues: event_venues)
    )
  end

  def form_view(event_venue)
    Views::EventVenues::Form.new(
      event_venue: event_venue,
      available_roles: roles_for(event_venue),
      sheet_mode: true,
      form_id: Views::EventVenues::Form.dom_id(event_venue),
      return_to_show: event_venue.new_record? && scoped_to_show?
    )
  end

  # A venue reached through its own show page only ever offers the role it was opened for.
  def roles_for(event_venue)
    return available_roles_for_edit if event_venue.persisted?
    return [ event_venue.role ].compact if scoped_to_show?

    available_roles
  end

  def scoped_to_show? = params[:return_to] == "venue"

  def event_venue_params
    permitted = params.expect(
      event_venue: [
        :name, :venue_type, :website,
        :role, :start_at, :end_at, :notes, :actual_cost, :status, :booked_at,
        { address_attributes: [ :id, :line1, :line2, :city, :state, :country ] }
      ]
    )
    permitted.delete(:role) if permitted[:role].blank?
    permitted.delete(:venue_type) if permitted[:venue_type].blank?
    permitted.delete(:status) if permitted[:status].blank?
    permitted.delete(:actual_cost) if permitted[:actual_cost].blank?
    permitted.delete(:booked_at) if permitted[:booked_at].blank?
    permitted
  end

  def available_roles
    taken = current_event.event_venues.pluck(:role)
    EventVenue.roles.keys.reject { |role| taken.include?(role) }
  end

  def available_roles_for_edit
    taken = current_event.event_venues.where.not(id: @event_venue.id).pluck(:role)
    EventVenue.roles.keys.reject { |role| taken.include?(role) }
  end
end
