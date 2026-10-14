# frozen_string_literal: true

class Views::GuestCategories::Body < Views::Base
  def self.table_body_dom_id = "guest-categories-table-body"

  def initialize(guest_categories:)
    @guest_categories = guest_categories
  end

  def view_template
    div(class: "flex items-start justify-between mb-6") do
      div do
        Heading(level: 2) { "Guest Categories" }
        Text(size: "2", weight: "muted") { "Organize your guest list into groups" }
      end

      unless limited_access?
        render Views::Shared::SheetFrame.new(
          frame_id: Views::GuestCategories::Form.frame_id(GuestCategory.new),
          src:      new_guest_category_path,
          title:    "Add Guest Category"
        ) do
          SheetTrigger do
            Button(variant: :primary) { "Add Category" }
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
      TableBody(id: self.class.table_body_dom_id) do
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
