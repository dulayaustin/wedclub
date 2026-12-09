class ChecklistGroupsController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_checklist, only: [ :new, :create ]
  before_action :set_checklist_group, only: [ :edit, :update, :destroy ]
  before_action :require_turbo_frame, only: [ :new, :edit ]

  def new
    render_sheet_panel(
      frame_id: Views::ChecklistGroups::Form.frame_id(checklist: @checklist, checklist_group: ChecklistGroup.new),
      content:  form_view(@checklist, ChecklistGroup.new)
    )
  end

  def edit
    checklist = @checklist_group.checklist

    render_sheet_panel(
      frame_id: Views::ChecklistGroups::Form.frame_id(checklist: checklist, checklist_group: @checklist_group),
      content:  form_view(checklist, @checklist_group)
    )
  end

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
        render turbo_stream: [ replace_body(checklist), toast_stream(notice) ]
      end
      format.html { redirect_to checklist_path(checklist), notice: notice }
    end
  end

  def respond_with_destroyed(checklist)
    notice = "Group deleted."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ replace_body(checklist), toast_stream(notice) ]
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

  def sheet_frame_fallback_path = checklist_path(@checklist || @checklist_group.checklist)

  def replace_body(checklist)
    replace_view(Views::Checklists::Body.dom_id(checklist), Views::Checklists::Body.new(checklist: checklist), method: :morph)
  end



  def form_stream(checklist, checklist_group)
    replace_view(
      Views::ChecklistGroups::Form.dom_id(checklist: checklist, checklist_group: checklist_group),
      form_view(checklist, checklist_group)
    )
  end

  def form_view(checklist, checklist_group)
    Views::ChecklistGroups::Form.new(
      checklist: checklist,
      checklist_group: checklist_group,
      sheet_mode: true,
      form_id: Views::ChecklistGroups::Form.dom_id(checklist: checklist, checklist_group: checklist_group)
    )
  end

  def checklist_group_params
    params.expect(checklist_group: [ :name ])
  end
end
