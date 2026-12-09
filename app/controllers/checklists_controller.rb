class ChecklistsController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_checklist, only: [ :show, :edit, :update, :destroy ]
  before_action :require_turbo_frame, only: [ :new, :edit ]

  def index
    render Views::Checklists::Index.new(checklists: current_event.checklists.order(:position, :name))
  end

  def show
    render Views::Checklists::Show.new(checklist: @checklist)
  end

  def new
    render_sheet_panel(frame_id: Views::Checklists::Form.frame_id(Checklist.new), content: form_view(Checklist.new))
  end

  def edit
    render_sheet_panel(frame_id: Views::Checklists::Form.frame_id(@checklist), content: form_view(@checklist))
  end

  def create
    @checklist = current_event.checklists.new(checklist_params)

    if @checklist.save
      respond_with_created(@checklist)
    else
      respond_with_form_error(@checklist, alert: "Could not add checklist.")
    end
  end

  def update
    if @checklist.update(checklist_params)
      respond_with_updated(@checklist)
    else
      respond_with_form_error(@checklist, alert: "Could not update checklist.")
    end
  end

  def destroy
    @checklist.destroy
    respond_with_destroyed(@checklist)
  end

  private

  def set_checklist
    @checklist = current_event.checklists.find_by(id: params[:id])
    redirect_to checklists_path, alert: "Checklist not found." unless @checklist
  end

  def respond_with_created(checklist)
    notice = "Checklist added."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.remove(Views::Checklists::EmptyRow.dom_id),
          append_view(Views::Checklists::Index.table_body_dom_id, Views::Checklists::Row.new(checklist: checklist)),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to checklists_path, notice: notice }
    end
  end

  def respond_with_updated(checklist)
    notice = "Checklist updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(
            Views::Checklists::Row.dom_id(checklist),
            Views::Checklists::Row.new(checklist: checklist),
            method: :morph
          ),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to checklists_path, notice: notice }
    end
  end

  def respond_with_destroyed(checklist)
    notice = "Checklist deleted."

    respond_to do |format|
      format.turbo_stream do
        streams = [ turbo_stream.remove(Views::Checklists::Row.dom_id(checklist)) ]
        if current_event.checklists.empty?
          streams << append_view(Views::Checklists::Index.table_body_dom_id, Views::Checklists::EmptyRow.new)
        end
        streams << toast_stream(notice)
        render turbo_stream: streams
      end
      format.html { redirect_to checklists_path, notice: notice }
    end
  end

  def respond_with_form_error(checklist, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::Checklists::Form.dom_id(checklist), form_view(checklist)),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to checklists_path, alert: alert }
    end
  end

  def sheet_frame_fallback_path = checklists_path

  def form_view(checklist)
    Views::Checklists::Form.new(
      checklist: checklist,
      sheet_mode: true,
      form_id: Views::Checklists::Form.dom_id(checklist)
    )
  end

  def checklist_params
    params.expect(checklist: [ :name ])
  end
end
