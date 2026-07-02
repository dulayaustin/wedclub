class EventsController < ApplicationController
  before_action :require_account
  before_action :require_account_owner, only: :update
  before_action :set_event, only: %i[show update]

  def index
    render Views::Events::Index.new(events: current_account.events)
  end

  def show
    render Views::Events::Show.new(event: @event)
  end

  def update
    if @event.update(event_params)
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace("event-row-#{@event.id}",
              render_to_string(Views::Events::Row.new(event: @event), layout: false)),
            turbo_stream.replace("event-show-content-#{@event.id}",
              render_to_string(Views::Events::ShowContent.new(event: @event), layout: false))
          ]
        end
        format.html { redirect_to event_path(@event), notice: "Event updated." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("event-edit-form-#{@event.id}",
            render_to_string(Views::Events::Form.new(event: @event,
              sheet_mode: true, form_id: "event-edit-form-#{@event.id}"), layout: false)),
            status: :unprocessable_entity
        end
        format.html { render Views::Events::Show.new(event: @event), status: :unprocessable_entity }
      end
    end
  end

  private

  def set_event
    @event = current_account.events.find(params[:id])
    set_event_session(@event)
  end

  def event_params
    params.expect(event: [ :title, :event_date, :theme ])
  end
end
