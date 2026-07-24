# frozen_string_literal: true

class Views::Checklists::Show < Views::Base
  def initialize(checklist:)
    @checklist = checklist
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new do
      div(class: "flex items-start justify-between mb-6") do
        div do
          Heading(level: 1) { @checklist.name }
          Text(size: "2", weight: "muted") { "Check items off as you go" }
        end

        div(class: "flex items-center gap-2") do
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
                  form_id: "checklist-group-form-#{@checklist.id}"
                )
              end
            end
          end

          render Views::ChecklistItems::AddSheet.new(checklist: @checklist)
        end
      end

      render Views::Checklists::Body.new(checklist: @checklist)
    end
  end
end
