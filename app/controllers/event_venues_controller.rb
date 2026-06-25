class EventVenuesController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_event_venue, only: [ :show, :update, :destroy ]

  def index
    render Views::EventVenues::Index.new(event_venues: current_event.event_venues.includes(:venue).order(:role))
  end

  def show
    render Views::EventVenues::Show.new(event_venue: @event_venue)
  end

  def create
    result = EventVenues::Create.new(
      event:              current_event,
      event_venue_params: event_venue_params,
      venue_params:       venue_params,
      new_venue_mode:     params[:new_venue_mode] == "1"
    ).call

    if result.success?
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.remove("event-venues-empty-row"),
            turbo_stream.append("event-venues-table-body",
              render_to_string(Views::EventVenues::Row.new(event_venue: result.event_venue), layout: false)),
            turbo_stream.replace("event-venues-add-button",
              render_to_string(Views::EventVenues::AddButton.new(
                event: current_event,
                event_venues: current_event.event_venues.reload,
                venues: Venue.includes(:address).order(:name),
                available_roles: available_roles
              ), layout: false))
          ]
        end
        format.html { redirect_to event_venues_path }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("event-venue-add-form",
            render_to_string(Views::EventVenues::Form.new(event_venue: result.event_venue,
              venue: result.venue,
              venues: Venue.includes(:address).order(:name),
              available_roles: available_roles,
              sheet_mode: true,
              form_id: "event-venue-add-form"), layout: false)),
            status: :unprocessable_entity
        end
        format.html { redirect_to event_venues_path, alert: "Could not add venue." }
      end
    end
  end

  def update
    if @event_venue.update(event_venue_params)
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace("event-venue-row-#{@event_venue.id}",
              render_to_string(Views::EventVenues::Row.new(event_venue: @event_venue), layout: false)),
            turbo_stream.replace("event-venue-show-content-#{@event_venue.id}",
              render_to_string(Views::EventVenues::ShowContent.new(event_venue: @event_venue), layout: false))
          ]
        end
        format.html { redirect_to event_venues_path }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("event-venue-edit-form-#{@event_venue.id}",
            render_to_string(Views::EventVenues::Form.new(event_venue: @event_venue,
              venues: Venue.includes(:address).order(:name),
              available_roles: available_roles_for_edit,
              sheet_mode: true,
              form_id: "event-venue-edit-form-#{@event_venue.id}"), layout: false)),
            status: :unprocessable_entity
        end
        format.html { redirect_to event_venues_path, alert: "Could not update venue." }
      end
    end
  end

  def destroy
    @event_venue.destroy
    remaining = current_event.event_venues.includes(:venue).order(:role)
    respond_to do |format|
      format.turbo_stream do
        streams = [ turbo_stream.remove("event-venue-row-#{@event_venue.id}") ]
        if remaining.empty?
          streams << turbo_stream.append("event-venues-table-body",
            render_to_string(Views::EventVenues::EmptyRow.new, layout: false))
        end
        streams << turbo_stream.replace("event-venues-add-button",
          render_to_string(Views::EventVenues::AddButton.new(
            event: current_event,
            event_venues: remaining,
            venues: Venue.includes(:address).order(:name),
            available_roles: available_roles
          ), layout: false))
        render turbo_stream: streams
      end
      format.html { redirect_to event_venues_path }
    end
  end

  private

  def set_event_venue
    @event_venue = current_event.event_venues.find_by(id: params[:id])
    redirect_to event_venues_path, alert: "Venue assignment not found." unless @event_venue
  end

  def event_venue_params
    permitted = params.expect(
      event_venue: [
        :venue_id, :role, :start_at, :end_at, :notes, :actual_cost, :status, :booked_at, :contract,
        { packages: [] },
        { payment_terms_attributes: [ [ :id, :_destroy, :description, :amount_type, :amount_value, :percentage, :offset_value, :offset_unit, :offset_direction, :anchor, :due_date, :position ] ] },
        { contact_persons_attributes: [ [ :id, :_destroy, :name, :role, :notes, :is_primary, :position,
          { contact_channels_attributes: [ [ :id, :_destroy, :channel_type, :value, :position ] ] } ] ] }
      ]
    )
    venue_id = permitted[:venue_id]
    permitted.delete(:venue_id) if venue_id.present? && !Venue.exists?(venue_id.to_i)
    permitted.delete(:role) if permitted[:role].blank?
    permitted.delete(:status) if permitted[:status].blank?
    permitted.delete(:actual_cost) if permitted[:actual_cost].blank?
    permitted.delete(:booked_at) if permitted[:booked_at].blank?
    permitted
  end

  def venue_params
    permitted = params.expect(venue: [ :name, :venue_type, :phone_number, :website,
      { address_attributes: [ :id, :line1, :line2, :city, :state, :country ] } ])
    permitted.delete(:venue_type) if permitted[:venue_type].blank?
    permitted
  end

  def available_roles
    taken = current_event.event_venues.pluck(:role)
    EventVenue.roles.keys.reject { |r| taken.include?(r) }
  end

  def available_roles_for_edit
    taken = current_event.event_venues.where.not(id: @event_venue.id).pluck(:role)
    EventVenue.roles.keys.reject { |r| taken.include?(r) }
  end
end
