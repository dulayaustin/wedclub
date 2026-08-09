# frozen_string_literal: true

class Views::ChecklistItems::AddSheet < Views::Base
  def self.dom_id(checklist) = "checklist-add-item-sheet-#{checklist.id}"

  def initialize(checklist:)
    @checklist = checklist
  end

  def view_template
    div(id: self.class.dom_id(@checklist)) do
      Sheet do
        SheetTrigger do
          Button(variant: :primary) { "Add Item" }
        end
        SheetContent(side: :right, class: "sm:max-w-lg") do
          SheetHeader do
            SheetTitle { "Add Item" }
          end
          SheetMiddle do
            render Views::ChecklistItems::Form.new(
              checklist: @checklist,
              checklist_item: ChecklistItem.new,
              sheet_mode: true,
              form_id: Views::ChecklistItems::Form.dom_id(checklist: @checklist, checklist_item: ChecklistItem.new)
            )
          end
        end
      end
    end
  end
end
