class EventVenues::ContractsController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_event_venue

  def create
    result = Attachments::Create.new(
      payable:         @event_venue,
      attachment_name: :contracts,
      files:           contract_params[:contracts]
    ).call

    if result.success?
      respond_to do |format|
        format.turbo_stream { render turbo_stream: success_streams }
        format.html { redirect_to event_venue_path(@event_venue) }
      end
    else
      @event_venue.errors.add(:contracts, "Please choose a file to upload.")
      respond_to do |format|
        format.turbo_stream { render turbo_stream: form_error_stream, status: :unprocessable_content }
        format.html { redirect_to event_venue_path(@event_venue), alert: "Could not update contract." }
      end
    end
  end

  def destroy
    @event_venue.contracts.attachments.find(params[:id]).purge
    @event_venue.reload
    respond_to do |format|
      format.turbo_stream { render turbo_stream: success_streams }
      format.html { redirect_to event_venue_path(@event_venue) }
    end
  end

  private

  def success_streams
    streams = [
      turbo_stream.replace("event-venue-row-#{@event_venue.id}",
        render_to_string(Views::EventVenues::Row.new(event_venue: @event_venue), layout: false)),
      turbo_stream.replace(Views::EventVenues::ShowHeader.dom_id(@event_venue),
        render_to_string(Views::EventVenues::ShowHeader.new(event_venue: @event_venue), layout: false)),
      turbo_stream.replace("event-venue-show-content-#{@event_venue.id}",
        render_to_string(Views::EventVenues::ShowContent.new(event_venue: @event_venue), layout: false))
    ]
    if form_id.present?
      streams << turbo_stream.replace(Views::Shared::AttachmentList.dom_id(form_id),
        render_to_string(Views::Shared::AttachmentList.new(payable: @event_venue, parent_param: "event_venue", attachment_name: :contracts, form_id: form_id), layout: false))
    end
    streams
  end

  def form_error_stream
    target = form_id.presence || "event-venue-contract-form-#{@event_venue.id}"
    turbo_stream.replace(target,
      render_to_string(Views::Shared::ContractForm.new(
        payable:      @event_venue,
        parent_param: "event_venue",
        form_url:     event_venue_contracts_path(@event_venue),
        form_id:      target), layout: false))
  end

  def set_event_venue
    @event_venue = current_event.event_venues.find_by(id: params[:event_venue_id])
    redirect_to event_venues_path, alert: "Venue assignment not found." unless @event_venue
  end

  def contract_params
    params.expect(event_venue: [ contracts: [] ])
  end

  def form_id
    params[:form_id]
  end
end
