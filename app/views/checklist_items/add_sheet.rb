# frozen_string_literal: true

class Views::ChecklistItems::AddSheet < Views::Base
  def self.dom_id(checklist) = "checklist-add-item-sheet-#{checklist.id}"

  def initialize(checklist:)
    @checklist = checklist
  end

  def view_template
    div(id: self.class.dom_id(@checklist)) do
      render Views::Shared::SheetFrame.new(
        frame_id: Views::ChecklistItems::Form.frame_id(checklist: @checklist, checklist_item: ChecklistItem.new),
        src:      new_checklist_checklist_item_path(@checklist),
        title:    "Add Item"
      ) do
        SheetTrigger do
          Button(variant: :primary) { "Add Item" }
        end
      end
    end
  end
end
