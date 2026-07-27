# frozen_string_literal: true

class Views::Guests::Index < Views::Base
  FILTERS = [
    [ "all", "All" ],
    [ "attended", "Attended" ],
    [ "pending", "Not yet" ]
  ].freeze

  def initialize(guests:, categories:, attendance_filter: "all", attended_count: 0, total_count: 0)
    @guests = guests
    @categories = categories
    @attendance_filter = attendance_filter
    @attended_count = attended_count
    @total_count = total_count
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

      render_filters

      Table do
        TableHeader(class: "hidden md:table-header-group") do
          TableRow do
            TableHead(class: "w-px") do
              span(class: "sr-only") { "Attended" }
            end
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
            render Views::Guests::EmptyRow.new(**empty_row_args)
          end
        end
      end
    end
  end

  private

  def render_filters
    div(class: "flex items-center gap-1 mb-4") do
      FILTERS.each do |value, label|
        Link(
          href: filter_href(value),
          variant: value == @attendance_filter ? :secondary : :ghost,
          size: :sm
        ) do
          plain label
          render Views::Guests::AttendanceCount.new(filter: value, count: count_for(value))
        end
      end
    end
  end

  def filter_href(value) = value == "all" ? guests_path : guests_path(attendance: value)

  def count_for(value)
    case value
    when "attended" then @attended_count
    when "pending"  then @total_count - @attended_count
    else @total_count
    end
  end

  def empty_row_args
    return {} if @attendance_filter == "all"

    { message: "No guests match this filter." }
  end
end
