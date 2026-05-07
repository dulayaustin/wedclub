class EventVenuesController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_event_venue, only: [ :update, :destroy ]

  def index
    render Views::EventVenues::Index.new(event_venues: current_event.event_venues.includes(:venue).order(:role))
  end

  def create
    event_venue = current_event.event_venues.new(event_venue_params)

    if event_venue.venue_id.blank? && params[:new_venue_mode] == "1"
      venue = Venue.new(venue_params)
      if venue.save
        event_venue.venue_id = venue.id
      else
        respond_to do |format|
          format.turbo_stream do
            render turbo_stream: turbo_stream.replace("event-venue-add-form",
              render_to_string(Views::EventVenues::Form.new(event_venue: event_venue,
                venue: venue,
                venues: Venue.order(:name),
                available_roles: available_roles,
                sheet_mode: true,
                form_id: "event-venue-add-form"), layout: false)),
              status: :unprocessable_entity
          end
          format.html { redirect_to event_venues_path, alert: "Could not add venue." }
        end
        return
      end
    end

    if event_venue.save
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.remove("event-venues-empty-row"),
            turbo_stream.append("event-venues-table-body",
              render_to_string(Views::EventVenues::EventVenueRow.new(event_venue: event_venue), layout: false)),
            turbo_stream.replace("event-venue-add-form",
              render_to_string(Views::EventVenues::Form.new(event_venue: EventVenue.new,
                venues: Venue.order(:name),
                available_roles: available_roles,
                sheet_mode: true,
                form_id: "event-venue-add-form"), layout: false))
          ]
        end
        format.html { redirect_to event_venues_path }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("event-venue-add-form",
            render_to_string(Views::EventVenues::Form.new(event_venue: event_venue,
              venues: Venue.order(:name),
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
          render turbo_stream: turbo_stream.replace("event-venue-row-#{@event_venue.id}",
            render_to_string(Views::EventVenues::EventVenueRow.new(event_venue: @event_venue), layout: false))
        end
        format.html { redirect_to event_venues_path }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("event-venue-edit-form-#{@event_venue.id}",
            render_to_string(Views::EventVenues::Form.new(event_venue: @event_venue,
              venues: Venue.order(:name),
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
    respond_to do |format|
      format.turbo_stream do
        streams = [ turbo_stream.remove("event-venue-row-#{@event_venue.id}") ]
        if current_event.event_venues.empty?
          streams << turbo_stream.append("event-venues-table-body",
            render_to_string(Views::EventVenues::EmptyRow.new, layout: false))
        end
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
    permitted = params.expect(event_venue: [ :venue_id, :role, :start_at, :end_at, :notes ])
    venue_id = permitted[:venue_id]
    permitted.delete(:venue_id) if venue_id.present? && !Venue.exists?(venue_id.to_i)
    permitted.delete(:role) if permitted[:role].blank?
    permitted
  end

  def venue_params
    permitted = params.expect(venue: [ :name, :venue_type, :address_line1, :address_line2, :city, :state, :country, :phone_number, :website ])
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
