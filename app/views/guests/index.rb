# frozen_string_literal: true

class Views::Guests::Index < Views::Base
  def self.table_body_dom_id = "guests-table-body"

  FILTERS = [
    [ "all", "All" ],
    [ "attending", "Attending" ],
    [ "declined", "Declined" ],
    [ "no_reply", "No reply" ]
  ].freeze

  def initialize(guests:, categories:, sort:, rsvp_filter: "all", rsvp_counts: {}, reorderable: false)
    @guests = guests
    @categories = categories
    @sort = sort
    @rsvp_filter = rsvp_filter
    @rsvp_counts = rsvp_counts
    @reorderable = reorderable
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(title: "Guest List", actions: (method(:render_add_sheet) unless limited_access?)) do
      render_filters

      Table do
        TableHeader(class: "hidden md:table-header-group") do
          TableRow do
            if @reorderable
              TableHead(class: "w-px") do
                span(class: "sr-only") { "Reorder" }
              end
            end
            TableHead(class: "w-px") { "RSVP" }
            sortable_head("First Name", "first_name")
            sortable_head("Last Name", "last_name")
            sortable_head("Age Group", "age_group")
            sortable_head("Guest Of", "guest_of")
            sortable_head("Category", "category")
            TableHead(class: "w-px") do
              span(class: "sr-only") { "Actions" }
            end
          end
        end
        TableBody(id: self.class.table_body_dom_id, data: table_body_data) do
          if @guests.any?
            @guests.each do |guest|
              render Views::Guests::Row.new(guest: guest, reorderable: @reorderable)
            end
          else
            render Views::Guests::EmptyRow.new(**empty_row_args)
          end
        end
      end
    end
  end

  private

  def render_add_sheet
    render Views::Shared::SheetFrame.new(
      frame_id: Views::Guests::Form.frame_id(Guest.new),
      src:      new_guest_path,
      title:    "Add Guest"
    ) do
      SheetTrigger do
        Button(variant: :primary) { "Add Guest" }
      end
    end
  end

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

  def table_body_data
    return {} unless @reorderable

    { controller: "sortable", sortable_url_value: reorder_guests_path, sortable_ids_param_value: "guest_ids[]" }
  end

  def sortable_head(label, column)
    render Views::Shared::SortableTableHead.new(
      label:  label,
      column: column,
      sort:   @sort,
      href:   sort_path(column)
    )
  end

  def sort_path(column)
    guests_path(filter_params.merge(@sort.next_query_params_for(column)))
  end

  def filter_href(value)
    guests_path(@sort.to_query_params.merge(value == "all" ? {} : { rsvp: value }))
  end

  def filter_params = @rsvp_filter == "all" ? {} : { rsvp: @rsvp_filter }

  def empty_row_args
    return { reorderable: @reorderable } if @rsvp_filter == "all"

    { message: "No guests match this filter.", reorderable: @reorderable }
  end
end
