# frozen_string_literal: true

class Views::GuestCategories::Index < Views::Base
  def initialize(guest_categories:)
    @guest_categories = guest_categories
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new do
      div(class: "flex items-center justify-between mb-6") do
        Heading(level: 1) { "Guest Categories" }

        Sheet do
          SheetTrigger do
            Button(variant: :primary) { "Add Category" }
          end
          SheetContent(side: :right, class: "sm:max-w-lg") do
            SheetHeader do
              SheetTitle { "Add Category" }
            end
            SheetMiddle do
              render Views::GuestCategories::Form.new(
                guest_category: GuestCategory.new,
                sheet_mode: true,
                form_id: "guest-category-add-form"
              )
            end
          end
        end
      end

      Table do
        TableHeader do
          TableRow do
            TableHead { "Name" }
            TableHead { "Actions" }
          end
        end
        TableBody(id: "guest-categories-table-body") do
          if @guest_categories.any?
            @guest_categories.each do |category|
              render Views::GuestCategories::CategoryRow.new(guest_category: category)
            end
          else
            render Views::GuestCategories::EmptyRow.new
          end
        end
      end
    end
  end
end
