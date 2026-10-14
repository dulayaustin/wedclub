class EventsController < ApplicationController
  before_action :require_account
  before_action :require_account_owner, only: :update
  before_action :set_event, only: %i[show edit update]
  before_action :require_turbo_frame, only: :edit

  def show
    render Views::Events::Show.new(event: @event, overview: overview)
  end

  def edit
    render_sheet_panel(frame_id: Views::Events::Form.frame_id(@event), content: form_view(@event))
  end

  def update
    if @event.update(event_params)
      respond_with_updated(@event)
    else
      respond_with_form_error(@event, alert: "Could not update event.")
    end
  end

  private

  def set_event
    @event = current_account.events.find(params[:id])
    set_event_session(@event)
  end

  def respond_with_updated(event)
    notice = "Event updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::Events::ShowHeader.dom_id(event), Views::Events::ShowHeader.new(event: event)),
          replace_view(Views::Events::ShowContent.dom_id(event),
            Views::Events::ShowContent.new(event: event, overview: overview)),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to event_path(event), notice: notice }
    end
  end

  def sheet_frame_fallback_path = event_path(@event)

  def respond_with_form_error(event, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::Events::Form.dom_id(event), form_view(event)),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html do
        flash.now[:alert] = alert
        render Views::Events::Show.new(event: event, overview: overview), status: :unprocessable_content
      end
    end
  end

  def form_view(event)
    Views::Events::Form.new(event: event, sheet_mode: true, form_id: Views::Events::Form.dom_id(event))
  end

  def overview
    Events::Overview.new(event: @event, include_cancelled: !limited_access?).call
  end

  def event_params
    params.expect(event: [ :title, :event_date, :theme ])
  end
end
