class ChecklistItemsController < ApplicationController
  before_action :require_account
  before_action :require_event
  before_action :set_checklist, only: [ :create, :reorder ]
  before_action :set_checklist_item, only: [ :update, :destroy ]

  def create
    item = @checklist.checklist_items.new(create_item_params)

    if item.save
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            replace_body(@checklist),
            reset_item_form(@checklist)
          ]
        end
        format.html { redirect_to checklist_path(@checklist), notice: "Item added." }
      end
    else
      form_id = create_item_form_id
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(form_id,
            render_to_string(Views::ChecklistItems::Form.new(checklist: @checklist, checklist_item: item,
              sheet_mode: true, form_id: form_id, hide_group: form_id.start_with?("checklist-item-form-group-")), layout: false)),
            status: :unprocessable_content
        end
        format.html { redirect_to checklist_path(@checklist), alert: "Could not add item." }
      end
    end
  end

  def update
    checklist = @checklist_item.checklist

    if @checklist_item.update(update_item_params)
      respond_to do |format|
        format.turbo_stream { render turbo_stream: replace_body(checklist) }
        format.html { redirect_to checklist_path(checklist), notice: "Item updated." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("checklist-item-edit-form-#{@checklist_item.id}",
            render_to_string(Views::ChecklistItems::Form.new(checklist: checklist, checklist_item: @checklist_item,
              sheet_mode: true, form_id: "checklist-item-edit-form-#{@checklist_item.id}"), layout: false)),
            status: :unprocessable_content
        end
        format.html { redirect_to checklist_path(checklist), alert: "Could not update item." }
      end
    end
  end

  def destroy
    checklist = @checklist_item.checklist
    @checklist_item.destroy
    respond_to do |format|
      format.turbo_stream { render turbo_stream: replace_body(checklist) }
      format.html { redirect_to checklist_path(checklist), notice: "Item deleted." }
    end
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

  def replace_body(checklist)
    turbo_stream.replace("checklist-body-#{checklist.id}",
      render_to_string(Views::Checklists::Body.new(checklist: checklist), layout: false))
  end

  def reset_item_form(checklist)
    turbo_stream.replace("checklist-item-form-#{checklist.id}",
      render_to_string(Views::ChecklistItems::Form.new(checklist: checklist, checklist_item: ChecklistItem.new,
        sheet_mode: true, form_id: "checklist-item-form-#{checklist.id}"), layout: false))
  end

  def create_item_form_id
    candidate = params[:form_id].to_s
    candidate.start_with?("checklist-item-form") ? candidate : "checklist-item-form-#{@checklist.id}"
  end

  def reorder_params
    params.permit(:checklist_group_id, checklist_item_ids: [])
  end

  def create_item_params
    params.expect(checklist_item: [ :content, :checklist_group_id, :due_date, :assigned_to ])
  end

  def update_item_params
    params.expect(checklist_item: [ :content, :checklist_group_id, :due_date, :assigned_to, :done ])
  end

  def set_checklist
    @checklist = current_event.checklists.find_by(id: params[:checklist_id])
    redirect_to checklists_path, alert: "Checklist not found." unless @checklist
  end

  def set_checklist_item
    @checklist_item = current_event.checklist_items.find_by(id: params[:id])
    redirect_to checklists_path, alert: "Item not found." unless @checklist_item
  end
end
