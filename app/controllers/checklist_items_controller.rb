class ChecklistItemsController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_checklist, only: [ :new, :create, :reorder ]
  before_action :set_checklist_item, only: [ :edit, :update, :destroy ]
  before_action :require_turbo_frame, only: [ :new, :edit ]

  def new
    checklist_group = @checklist.checklist_groups.find_by(id: params[:checklist_group_id])

    render_sheet_panel(
      frame_id: new_item_frame_id(checklist_group),
      content:  new_item_form_view(checklist_group)
    )
  end

  def edit
    checklist = @checklist_item.checklist

    render_sheet_panel(
      frame_id: Views::ChecklistItems::Form.frame_id(checklist: checklist, checklist_item: @checklist_item),
      content:  edit_item_form_view(checklist, @checklist_item)
    )
  end

  def create
    @checklist_item = @checklist.checklist_items.new(create_item_params)

    if @checklist_item.save
      respond_with_created(@checklist)
    else
      respond_with_form_error(@checklist, @checklist_item, alert: "Could not add item.")
    end
  end

  def update
    checklist = @checklist_item.checklist

    if @checklist_item.update(update_item_params)
      respond_with_refresh(checklist, notice: ("Item updated." unless done_toggle?))
    else
      respond_with_form_error(checklist, @checklist_item, alert: "Could not update item.")
    end
  end

  def destroy
    checklist = @checklist_item.checklist
    @checklist_item.destroy

    respond_with_refresh(checklist, notice: "Item deleted.")
  end

  def reorder
    result = ChecklistItems::Reorder.new(
      checklist: @checklist,
      checklist_group_id: reorder_params[:checklist_group_id],
      checklist_item_ids: reorder_params[:checklist_item_ids]
    ).call

    render turbo_stream: replace_body(@checklist),
           status: result.success? ? :ok : :unprocessable_content
  end

  private

  def set_checklist
    @checklist = current_event.checklists.find_by(id: params[:checklist_id])
    redirect_to checklists_path, alert: "Checklist not found." unless @checklist
  end

  def set_checklist_item
    @checklist_item = current_event.checklist_items.find_by(id: params[:id])
    redirect_to checklists_path, alert: "Item not found." unless @checklist_item
  end

  def respond_with_created(checklist)
    notice = "Item added."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [ replace_body(checklist), toast_stream(notice) ]
      end
      format.html { redirect_to checklist_path(checklist), notice: notice }
    end
  end

  def respond_with_refresh(checklist, notice: nil)
    respond_to do |format|
      format.turbo_stream do
        streams = [ replace_body(checklist) ]
        streams << toast_stream(notice) if notice.present?
        render turbo_stream: streams
      end
      format.html { redirect_to checklist_path(checklist), notice: notice }
    end
  end

  def respond_with_form_error(checklist, checklist_item, alert:)
    form_id = checklist_item.persisted? ? edit_item_form_id(checklist, checklist_item) : create_item_form_id

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(
            form_id,
            Views::ChecklistItems::Form.new(
              checklist: checklist,
              checklist_item: checklist_item,
              sheet_mode: true,
              form_id: form_id,
              hide_group: Views::ChecklistItems::Form.group_scoped?(form_id)
            )
          ),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html { redirect_to checklist_path(checklist), alert: alert }
    end
  end

  def sheet_frame_fallback_path = checklist_path(@checklist || @checklist_item.checklist)

  def replace_body(checklist)
    replace_view(Views::Checklists::Body.dom_id(checklist), Views::Checklists::Body.new(checklist: checklist), method: :morph)
  end


  def edit_item_form_id(checklist, checklist_item)
    Views::ChecklistItems::Form.dom_id(checklist: checklist, checklist_item: checklist_item)
  end

  def new_item_frame_id(checklist_group)
    return Views::ChecklistItems::Form.group_frame_id(checklist_group) if checklist_group

    Views::ChecklistItems::Form.frame_id(checklist: @checklist, checklist_item: ChecklistItem.new)
  end

  def new_item_form_view(checklist_group)
    checklist_item = ChecklistItem.new(checklist_group: checklist_group)
    form_id = if checklist_group
      Views::ChecklistItems::Form.group_dom_id(checklist_group)
    else
      Views::ChecklistItems::Form.dom_id(checklist: @checklist, checklist_item: checklist_item)
    end

    Views::ChecklistItems::Form.new(
      checklist: @checklist,
      checklist_item: checklist_item,
      sheet_mode: true,
      form_id: form_id,
      hide_group: checklist_group.present?
    )
  end

  def edit_item_form_view(checklist, checklist_item)
    Views::ChecklistItems::Form.new(
      checklist: checklist,
      checklist_item: checklist_item,
      sheet_mode: true,
      form_id: edit_item_form_id(checklist, checklist_item)
    )
  end

  def create_item_form_id
    candidate = params[:form_id].to_s
    return candidate if Views::ChecklistItems::Form.add_form_id?(candidate)

    Views::ChecklistItems::Form.dom_id(checklist: @checklist, checklist_item: ChecklistItem.new)
  end

  def done_toggle?
    update_item_params.keys == [ "done" ]
  end

  def reorder_params
    params.permit(:checklist_group_id, checklist_item_ids: [])
  end

  def create_item_params
    params.expect(checklist_item: [ :content, :checklist_group_id, :due_date, :assigned_to, :notes ])
  end

  def update_item_params
    params.expect(checklist_item: [ :content, :checklist_group_id, :due_date, :assigned_to, :notes, :done ])
  end
end
