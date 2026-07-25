# frozen_string_literal: true

class Views::ChecklistItems::AddSheet < Views::Base
  def initialize(checklist:)
    @checklist = checklist
  end

  def view_template
    div(id: "checklist-add-item-sheet-#{@checklist.id}") do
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
              form_id: "checklist-item-form-#{@checklist.id}"
            )
          end
        end
      end
    end
  end
end
