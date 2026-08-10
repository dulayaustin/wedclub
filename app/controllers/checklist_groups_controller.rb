class ChecklistGroupsController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_checklist, only: [ :create ]
  before_action :set_checklist_group, only: [ :update, :destroy ]

  def create
    @checklist_group = @checklist.checklist_groups.new(checklist_group_params)

    if @checklist_group.save
      respond_with_created(@checklist)
    else
      respond_with_form_error(@checklist, @checklist_group, alert: "Could not add group.")
    end
  end

  def update
    checklist = @checklist_group.checklist

    if @checklist_group.update(checklist_group_params)
      respond_with_updated(checklist)
    else
      respond_with_form_error(checklist, @checklist_group, alert: "Could not update group.")
    end
  end

  def destroy
    checklist = @checklist_group.checklist
    @checklist_group.destroy

    respond_with_destroyed(checklist)
  end

  private

  def set_checklist
    @checklist = current_event.checklists.find_by(id: params[:checklist_id])
    redirect_to checklists_path, alert: "Checklist not found." unless @checklist
  end

  def set_checklist_group
    @checklist_group = current_event.checklist_groups.find_by(id: params[:id])
    redirect_to checklists_path, alert: "Group not found." unless @checklist_group
  end

  def respond_with_created(checklist)
    notice = "Group added."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_body(checklist),
          reset_group_form(checklist),
          reset_item_form(checklist),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to checklist_path(checklist), notice: notice }
    end
  end

  def respond_with_updated(checklist)
    notice = "Group updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ replace_body(checklist), reset_item_form(checklist), toast_stream(notice) ]
      end
      format.html { redirect_to checklist_path(checklist), notice: notice }
    end
  end

  def respond_with_destroyed(checklist)
    notice = "Group deleted."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ replace_body(checklist), reset_item_form(checklist), toast_stream(notice) ]
      end
      format.html { redirect_to checklist_path(checklist), notice: notice }
    end
  end

  def respond_with_form_error(checklist, checklist_group, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ form_stream(checklist, checklist_group), toast_stream(alert, variant: :error) ],
               status: :unprocessable_content
      end
      format.html { redirect_to checklist_path(checklist), alert: alert }
    end
  end

  def replace_body(checklist)
    replace_view(Views::Checklists::Body.dom_id(checklist), Views::Checklists::Body.new(checklist: checklist))
  end

  def reset_group_form(checklist)
    form_stream(checklist, ChecklistGroup.new)
  end

  def reset_item_form(checklist)
    replace_view(
      Views::ChecklistItems::AddSheet.dom_id(checklist),
      Views::ChecklistItems::AddSheet.new(checklist: checklist)
    )
  end

  def form_stream(checklist, checklist_group)
    form_id = Views::ChecklistGroups::Form.dom_id(checklist: checklist, checklist_group: checklist_group)

    replace_view(
      form_id,
      Views::ChecklistGroups::Form.new(
        checklist: checklist,
        checklist_group: checklist_group,
        sheet_mode: true,
        form_id: form_id
      )
    )
  end

  def checklist_group_params
    params.expect(checklist_group: [ :name ])
  end
end
