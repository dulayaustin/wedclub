class EventVenues::ContractsController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_event_venue

  def update
    if @event_venue.update(contract_params)
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace("event-venue-row-#{@event_venue.id}",
              render_to_string(Views::EventVenues::Row.new(event_venue: @event_venue), layout: false)),
            turbo_stream.replace(Views::EventVenues::ShowHeader.dom_id(@event_venue),
              render_to_string(Views::EventVenues::ShowHeader.new(event_venue: @event_venue), layout: false)),
            turbo_stream.replace("event-venue-show-content-#{@event_venue.id}",
              render_to_string(Views::EventVenues::ShowContent.new(event_venue: @event_venue), layout: false))
          ]
        end
        format.html { redirect_to event_venue_path(@event_venue) }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("event-venue-contract-form-#{@event_venue.id}",
            render_to_string(Views::Shared::ContractForm.new(
              payable:      @event_venue,
              parent_param: "event_venue",
              form_url:     event_venue_contract_path(@event_venue),
              form_id:      "event-venue-contract-form-#{@event_venue.id}"), layout: false)),
            status: :unprocessable_entity
        end
        format.html { redirect_to event_venue_path(@event_venue), alert: "Could not update contract." }
      end
    end
  end

  private

  def set_event_venue
    @event_venue = current_event.event_venues.find_by(id: params[:event_venue_id])
    redirect_to event_venues_path, alert: "Venue assignment not found." unless @event_venue
  end

  def contract_params
    params.expect(event_venue: [ :contract ])
  end
end
