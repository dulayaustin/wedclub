# frozen_string_literal: true

class Views::Guests::Index < Views::Base
  def initialize(guests:, categories:)
    @guests = guests
    @categories = categories
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new do
      div(class: "flex items-center justify-between mb-6") do
        Heading(level: 1) { "Guest List" }

        Sheet do
          SheetTrigger do
            Button(variant: :primary) { "Add Guest" }
          end
          SheetContent(side: :right, class: "sm:max-w-lg") do
            SheetHeader do
              SheetTitle { "Add Guest" }
            end
            SheetMiddle do
              render Views::Guests::Form.new(
                guest: Guest.new,
                categories: @categories,
                sheet_mode: true,
                form_id: "guest-add-form"
              )
            end
          end
        end
      end

      Table do
        TableHeader(class: "hidden md:table-header-group") do
          TableRow do
            TableHead { "First Name" }
            TableHead { "Last Name" }
            TableHead { "Age Group" }
            TableHead { "Guest Of" }
            TableHead { "Category" }
            TableHead(class: "w-px") do
              span(class: "sr-only") { "Actions" }
            end
          end
        end
        TableBody(id: "guests-table-body") do
          if @guests.any?
            @guests.each do |guest|
              render Views::Guests::Row.new(guest: guest)
            end
          else
            render Views::Guests::EmptyRow.new
          end
        end
      end
    end
  end
end
