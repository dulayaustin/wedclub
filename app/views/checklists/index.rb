# frozen_string_literal: true

class Views::Checklists::Index < Views::Base
  def initialize(checklists:)
    @checklists = checklists
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new do
      div(class: "flex items-start justify-between mb-6") do
        div do
          Heading(level: 1) { "Checklists" }
          Text(size: "2", weight: "muted") { "Track things to bring, submit, and do for the big day" }
        end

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
                form_id: "checklist-add-form"
              )
            end
          end
        end
      end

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
        TableBody(id: "checklists-table-body") do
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
end
