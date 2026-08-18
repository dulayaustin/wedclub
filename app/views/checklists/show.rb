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
    render Views::Shared::SheetFrame.new(
      frame_id: Views::ChecklistGroups::Form.frame_id(checklist: @checklist, checklist_group: ChecklistGroup.new),
      src:      new_checklist_checklist_group_path(@checklist),
      title:    "Add Group"
    ) do
      SheetTrigger do
        Button(variant: :outline) { "Add Group" }
      end
    end

    render Views::ChecklistItems::AddSheet.new(checklist: @checklist)
  end
end
