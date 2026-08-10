class EventVenues::PackagesController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_event_venue

  def create
    result = Attachments::Create.new(
      payable:         @event_venue,
      attachment_name: :packages,
      files:           package_params[:packages]
    ).call

    if result.success?
      respond_with_refresh(notice: "Packages saved.")
    else
      @event_venue.errors.add(:packages, "Please choose a file to upload.")
      respond_with_form_error(alert: "Could not update packages.")
    end
  end

  def destroy
    @event_venue.packages.attachments.find(params[:id]).purge
    @event_venue.reload

    respond_with_refresh(notice: "Package deleted.")
  end

  private

  def set_event_venue
    @event_venue = current_event.event_venues.find_by(id: params[:event_venue_id])
    redirect_to event_venues_path, alert: "Venue assignment not found." unless @event_venue
  end

  def respond_with_refresh(notice: nil)
    respond_to do |format|
      format.turbo_stream do
        streams = success_streams
        streams << toast_stream(notice) if notice.present?
        render turbo_stream: streams
      end
      format.html { redirect_to event_venue_path(@event_venue), notice: notice }
    end
  end

  def respond_with_form_error(alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ form_error_stream, toast_stream(alert, variant: :error) ],
               status: :unprocessable_content
      end
      format.html { redirect_to event_venue_path(@event_venue), alert: alert }
    end
  end

  def success_streams
    streams = [
      replace_view(Views::EventVenues::Row.dom_id(@event_venue),
        Views::EventVenues::Row.new(event_venue: @event_venue)),
      replace_view(Views::EventVenues::ShowHeader.dom_id(@event_venue),
        Views::EventVenues::ShowHeader.new(event_venue: @event_venue)),
      replace_view(Views::EventVenues::ShowContent.dom_id(@event_venue),
        Views::EventVenues::ShowContent.new(event_venue: @event_venue))
    ]
    if form_id.present?
      streams << replace_view(
        Views::Shared::AttachmentList.dom_id(form_id),
        Views::Shared::AttachmentList.new(payable: @event_venue, parent_param: "event_venue",
          attachment_name: :packages, form_id: form_id)
      )
    end
    streams
  end

  def form_error_stream
    target = form_id.presence || Views::Shared::PackagesForm.dom_id(@event_venue)

    replace_view(
      target,
      Views::Shared::PackagesForm.new(
        payable:      @event_venue,
        parent_param: "event_venue",
        form_url:     event_venue_packages_path(@event_venue),
        form_id:      target
      )
    )
  end

  def package_params
    params.expect(event_venue: [ packages: [] ])
  end

  def form_id
    params[:form_id]
  end
end
