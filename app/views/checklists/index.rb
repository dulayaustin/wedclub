# frozen_string_literal: true

class Views::Checklists::Index < Views::Base
  def self.table_body_dom_id = "checklists-table-body"

  def initialize(checklists:)
    @checklists = checklists
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(
      title: "Checklists",
      subtitle: "Track things to bring, submit, and do for the big day",
      actions: method(:render_add_sheet)
    ) do
      Table do
        TableHeader(class: "hidden md:table-header-group") do
          TableRow do
            TableHead { "Name" }
            TableHead(class: "w-48") { "Progress" }
            TableHead(class: "w-px") do
              span(class: "sr-only") { "Actions" }
            end
          end
        end
        TableBody(id: self.class.table_body_dom_id) do
          if @checklists.any?
            @checklists.each do |checklist|
              render Views::Checklists::Row.new(checklist: checklist)
            end
          else
            render Views::Checklists::EmptyRow.new
          end
        end
      end
    end
  end

  private

  def render_add_sheet
    Sheet do
      SheetTrigger do
        Button(variant: :primary) { "Add Checklist" }
      end
      SheetContent(side: :right, class: "sm:max-w-lg") do
        SheetHeader do
          SheetTitle { "Add Checklist" }
        end
        SheetMiddle do
          render Views::Checklists::Form.new(
            checklist: Checklist.new,
            sheet_mode: true,
            form_id: Views::Checklists::Form.dom_id(Checklist.new)
          )
        end
      end
    end
  end
end
