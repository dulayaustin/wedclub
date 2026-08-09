class ChecklistGroupsController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_checklist, only: [ :create ]
  before_action :set_checklist_group, only: [ :update, :destroy ]

  def create
    group = @checklist.checklist_groups.new(checklist_group_params)

    if group.save
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            replace_body(@checklist),
            reset_group_form(@checklist),
            reset_item_form(@checklist)
          ]
        end
        format.html { redirect_to checklist_path(@checklist), notice: "Group added." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("checklist-group-form-#{@checklist.id}",
            render_to_string(Views::ChecklistGroups::Form.new(checklist: @checklist, checklist_group: group,
              sheet_mode: true, form_id: "checklist-group-form-#{@checklist.id}"), layout: false)),
            status: :unprocessable_content
        end
        format.html { redirect_to checklist_path(@checklist), alert: "Could not add group." }
      end
    end
  end

  def update
    checklist = @checklist_group.checklist

    if @checklist_group.update(checklist_group_params)
      respond_to do |format|
        format.turbo_stream { render turbo_stream: [ replace_body(checklist), reset_item_form(checklist) ] }
        format.html { redirect_to checklist_path(checklist), notice: "Group updated." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("checklist-group-edit-form-#{@checklist_group.id}",
            render_to_string(Views::ChecklistGroups::Form.new(checklist: checklist, checklist_group: @checklist_group,
              sheet_mode: true, form_id: "checklist-group-edit-form-#{@checklist_group.id}"), layout: false)),
            status: :unprocessable_content
        end
        format.html { redirect_to checklist_path(checklist), alert: "Could not update group." }
      end
    end
  end

  def destroy
    checklist = @checklist_group.checklist
    @checklist_group.destroy
    respond_to do |format|
      format.turbo_stream { render turbo_stream: [ replace_body(checklist), reset_item_form(checklist) ] }
      format.html { redirect_to checklist_path(checklist), notice: "Group deleted." }
    end
  end

  private

  def replace_body(checklist)
    turbo_stream.replace("checklist-body-#{checklist.id}",
      render_to_string(Views::Checklists::Body.new(checklist: checklist), layout: false))
  end

  def reset_group_form(checklist)
    turbo_stream.replace("checklist-group-form-#{checklist.id}",
      render_to_string(Views::ChecklistGroups::Form.new(checklist: checklist, checklist_group: ChecklistGroup.new,
        sheet_mode: true, form_id: "checklist-group-form-#{checklist.id}"), layout: false))
  end

  def reset_item_form(checklist)
    turbo_stream.replace("checklist-add-item-sheet-#{checklist.id}",
      render_to_string(Views::ChecklistItems::AddSheet.new(checklist: checklist), layout: false))
  end

  def checklist_group_params
    params.expect(checklist_group: [ :name ])
  end

  def set_checklist
    @checklist = current_event.checklists.find_by(id: params[:checklist_id])
    redirect_to checklists_path, alert: "Checklist not found." unless @checklist
  end

  def set_checklist_group
    @checklist_group = current_event.checklist_groups.find_by(id: params[:id])
    redirect_to checklists_path, alert: "Group not found." unless @checklist_group
  end
end
