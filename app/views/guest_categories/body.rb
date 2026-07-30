# frozen_string_literal: true

class Views::GuestCategories::Body < Views::Base
  def initialize(guest_categories:, heading_level: 1)
    @guest_categories = guest_categories
    @heading_level = heading_level
  end

  def view_template
    div(class: "flex items-start justify-between mb-6") do
      div do
        Heading(level: @heading_level) { "Guest Categories" }
        Text(size: "2", weight: "muted") { "Organize your guest list into groups" }
      end

      Sheet do
        SheetTrigger do
          Button(variant: :primary) { "Add Category" }
        end
        SheetContent(side: :right, class: "sm:max-w-lg") do
          SheetHeader do
            SheetTitle { "Add Guest Category" }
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
          TableHead(class: "w-32") { "Guests" }
          TableHead(class: "w-px") do
            span(class: "sr-only") { "Actions" }
          end
        end
      end
      TableBody(id: "guest-categories-table-body") do
        if @guest_categories.any?
          @guest_categories.each do |category|
            render Views::GuestCategories::Row.new(guest_category: category)
          end
        else
          render Views::GuestCategories::EmptyRow.new
        end
      end
    end
  end
end
