class ChecklistsController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_checklist, only: [ :show, :update, :destroy ]

  def index
    render Views::Checklists::Index.new(checklists: current_event.checklists.order(:position, :name))
  end

  def show
    render Views::Checklists::Show.new(checklist: @checklist)
  end

  def create
    checklist = current_event.checklists.new(checklist_params)

    if checklist.save
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.remove("checklists-empty-row"),
            turbo_stream.append("checklists-table-body",
              render_to_string(Views::Checklists::Row.new(checklist: checklist), layout: false)),
            turbo_stream.replace("checklist-add-form",
              render_to_string(Views::Checklists::Form.new(checklist: Checklist.new,
                sheet_mode: true, form_id: "checklist-add-form"), layout: false))
          ]
        end
        format.html { redirect_to checklists_path, notice: "Checklist added." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("checklist-add-form",
            render_to_string(Views::Checklists::Form.new(checklist: checklist,
              sheet_mode: true, form_id: "checklist-add-form"), layout: false)),
            status: :unprocessable_content
        end
        format.html { redirect_to checklists_path, alert: "Could not add checklist." }
      end
    end
  end

  def update
    if @checklist.update(checklist_params)
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("checklist-row-#{@checklist.id}",
            render_to_string(Views::Checklists::Row.new(checklist: @checklist), layout: false))
        end
        format.html { redirect_to checklists_path, notice: "Checklist updated." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("checklist-edit-form-#{@checklist.id}",
            render_to_string(Views::Checklists::Form.new(checklist: @checklist,
              sheet_mode: true, form_id: "checklist-edit-form-#{@checklist.id}"), layout: false)),
            status: :unprocessable_content
        end
        format.html { redirect_to checklists_path, alert: "Could not update checklist." }
      end
    end
  end

  def destroy
    @checklist.destroy
    respond_to do |format|
      format.turbo_stream do
        streams = [ turbo_stream.remove("checklist-row-#{@checklist.id}") ]
        if current_event.checklists.empty?
          streams << turbo_stream.append("checklists-table-body",
            render_to_string(Views::Checklists::EmptyRow.new, layout: false))
        end
        render turbo_stream: streams
      end
      format.html { redirect_to checklists_path, notice: "Checklist deleted." }
    end
  end

  private

  def checklist_params
    params.expect(checklist: [ :name ])
  end

  def set_checklist
    @checklist = current_event.checklists.find_by(id: params[:id])
    redirect_to checklists_path, alert: "Checklist not found." unless @checklist
  end
end
