class EventsController < ApplicationController
  before_action :require_account
  before_action :require_full_access, only: %i[edit update]
  before_action :require_business_owner, only: %i[new create]
  before_action :set_event, only: %i[show edit update]
  before_action :require_turbo_frame, only: %i[new edit]

  def index
    render Views::Events::Index.new(events: accessible_events.includes(:account, :members).order(:event_date, :created_at))
  end

  def new
    event = current_account.events.new
    render_sheet_panel(frame_id: Views::Events::Form.frame_id(event), content: form_view(event))
  end

  def show
    render Views::Events::Show.new(event: @event, overview: overview)
  end

  def edit
    render_sheet_panel(frame_id: Views::Events::Form.frame_id(@event), content: form_view(@event))
  end

  def create
    event = current_account.events.new(event_params)

    if event.save
      respond_with_created(event)
    else
      respond_with_form_error(event, alert: "Could not add event.")
    end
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
    @event = accessible_events.find_by(id: params[:id])
    if @event
      set_event_session(@event)
    else
      redirect_to events_path, alert: "Event not found."
    end
  end

  def respond_with_created(event)
    notice = "Event added."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.remove(Views::Events::EmptyRow.dom_id),
          append_view(Views::Events::Index.table_body_dom_id, Views::Events::Row.new(event: event)),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to events_path, notice: notice }
    end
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

  def respond_with_form_error(event, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::Events::Form.dom_id(event), form_view(event)),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html do
        if event.persisted?
          flash.now[:alert] = alert
          render Views::Events::Show.new(event: event, overview: overview), status: :unprocessable_content
        else
          redirect_to events_path, alert: alert
        end
      end
    end
  end

  def sheet_frame_fallback_path = @event ? event_path(@event) : events_path

  def form_view(event)
    Views::Events::Form.new(event: event, sheet_mode: true, form_id: Views::Events::Form.dom_id(event))
  end

  def overview
    Events::Overview.new(event: @event, include_cancelled: !limited_access?).call
  end

  def event_params
    params.expect(event: [ :title, :event_date, :theme_description, :hashtag, theme_colors: [ [ :name, :hex ] ] ])
  end
end
