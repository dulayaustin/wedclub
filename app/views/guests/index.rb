# frozen_string_literal: true

class Views::Guests::Index < Views::Base
  FILTERS = [
    [ "all", "All" ],
    [ "attending", "Attending" ],
    [ "declined", "Declined" ],
    [ "no_reply", "No reply" ]
  ].freeze

  def initialize(guests:, categories:, rsvp_filter: "all", rsvp_counts: {})
    @guests = guests
    @categories = categories
    @rsvp_filter = rsvp_filter
    @rsvp_counts = rsvp_counts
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
            TableHead(class: "w-px") { "RSVP" }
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
          variant: value == @rsvp_filter ? :secondary : :ghost,
          size: :sm
        ) do
          plain label
          render Views::Guests::RsvpCount.new(filter: value, count: @rsvp_counts.fetch(value, 0))
        end
      end
    end
  end

  def filter_href(value) = value == "all" ? guests_path : guests_path(rsvp: value)

  def empty_row_args
    return {} if @rsvp_filter == "all"

    { message: "No guests match this filter." }
  end
end
