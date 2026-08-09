# frozen_string_literal: true

class Views::Checklists::Show < Views::Base
  def initialize(checklist:)
    @checklist = checklist
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(
      title: @checklist.name,
      subtitle: "Check items off as you go",
      actions: method(:render_actions)
    ) do
      render Views::Checklists::Body.new(checklist: @checklist)
    end
  end

  private

  def render_actions
    Sheet do
      SheetTrigger do
        Button(variant: :outline) { "Add Group" }
      end
      SheetContent(side: :right, class: "sm:max-w-lg") do
        SheetHeader do
          SheetTitle { "Add Group" }
        end
        SheetMiddle do
          render Views::ChecklistGroups::Form.new(
            checklist: @checklist,
            checklist_group: ChecklistGroup.new,
            sheet_mode: true,
            form_id: Views::ChecklistGroups::Form.dom_id(checklist: @checklist, checklist_group: ChecklistGroup.new)
          )
        end
      end
    end

    render Views::ChecklistItems::AddSheet.new(checklist: @checklist)
  end
end
