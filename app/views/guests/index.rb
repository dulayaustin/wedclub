# frozen_string_literal: true

class Views::Guests::Index < Views::Base
  include Views::Guests::SortableList

  UNGROUPED_MESSAGE = "No ungrouped guests. Drag a guest here to take it out of its group."
  STATIC_UNGROUPED_MESSAGE = "No ungrouped guests."

  def self.table_dom_id = "guests-table"

  def self.table_body_dom_id = "guests-table-body"

  FILTERS = [
    [ "all", "All" ],
    [ "attending", "Attending" ],
    [ "declined", "Declined" ],
    [ "no_reply", "No reply" ]
  ].freeze

  SORT_COLUMNS = [
    [ "First Name", "first_name" ],
    [ "Last Name", "last_name" ],
    [ "Age Group", "age_group" ],
    [ "Guest Of", "guest_of" ],
    [ "Category", "category" ],
    [ "Tags", "tags" ],
    [ "Priority", "priority" ]
  ].freeze

  def initialize(guests:, categories:, guest_groups:, sort:, rsvp_filter: "all", rsvp_counts: {}, plus_one_count: 0, reorderable: false)
    @guests = guests.to_a
    @categories = categories
    @guest_groups = guest_groups.to_a
    @sort = sort
    @rsvp_filter = rsvp_filter
    @rsvp_counts = rsvp_counts
    @plus_one_count = plus_one_count
    @reorderable = reorderable
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(title: "Guest List", actions: (method(:render_add_sheets) unless limited_access?)) do
      render_filters

      Table(id: self.class.table_dom_id) do
        TableHeader(class: "hidden lg:table-header-group") do
          TableRow do
            TableHead(class: "w-px") do
              span(class: "sr-only") { "Reorder" }
            end
            TableHead(class: "w-px") { "RSVP" }
            SORT_COLUMNS.each { |label, column| sortable_head(label, column) }
            TableHead(class: "w-px") do
              span(class: "sr-only") { "Actions" }
            end
          end
        end
        TableBody(id: self.class.table_body_dom_id, data: table_body_data) do
          guests_in_group(nil).each do |guest|
            render Views::Guests::Row.new(guest: guest, reorderable: @reorderable)
          end
          render Views::Guests::EmptyRow.new(**empty_row_args) if @guests.empty?
          render Views::GuestGroups::PlaceholderRow.new(message: ungrouped_message) if @guest_groups.any?
        end

        @guest_groups.each do |guest_group|
          render Views::GuestGroups::Section.new(
            guest_group:   guest_group,
            guests:        guests_in_group(guest_group.id),
            reorderable:   @reorderable,
            **group_empty_message_args
          )
        end
      end
    end
  end

  private

  def render_add_sheets
    div(class: "flex items-center gap-2") do
      render Views::Shared::SheetFrame.new(
        frame_id: Views::GuestGroups::Form.frame_id(GuestGroup.new),
        src:      new_guest_group_path,
        title:    "Add Group"
      ) do
        SheetTrigger do
          Button(variant: :outline) { "Add Group" }
        end
      end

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
  end

  def guests_in_group(guest_group_id)
    @guests_by_group ||= @guests.group_by(&:guest_group_id)
    @guests_by_group.fetch(guest_group_id, [])
  end

  def render_filters
    div(class: "flex items-start justify-between gap-2 mb-4") do
      div(class: "flex flex-wrap items-center gap-1") do
        FILTERS.each do |value, label|
          Link(
            href: filter_href(value),
            variant: value == @rsvp_filter ? :secondary : :ghost,
            size: :sm
          ) do
            plain label
            render Views::Guests::RsvpCount.new(
              filter: value,
              count: @rsvp_counts.fetch(value, 0),
              plus_one_count: value == "all" ? @plus_one_count : 0
            )
          end
        end
      end
      div(class: "lg:hidden") { render_sort_menu }
    end
  end

  def render_sort_menu
    DropdownMenu(options: { placement: "bottom-end" }) do
      DropdownMenuTrigger do
        Button(variant: :ghost, size: :sm, aria: { label: "Sort guests" }) do
          heroicon "arrows-up-down", variant: :outline, options: { class: "size-4" }
          plain "Sort"
        end
      end
      DropdownMenuContent(class: "w-44") do
        SORT_COLUMNS.each { |label, column| sort_menu_item(label, column) }
      end
    end
  end

  def sort_menu_item(label, column)
    DropdownMenuItem(
      href: sort_path(column),
      class: "justify-between gap-2",
      aria: { current: (@sort.active?(column) ? "true" : nil) },
      data: { turbo_prefetch: "false" }
    ) do
      plain label
      sort_menu_indicator if @sort.active?(column)
    end
  end

  def sort_menu_indicator
    icon = @sort.ascending? ? "arrow-long-up" : "arrow-long-down"
    heroicon icon, variant: :outline, options: { class: "size-3.5" }
    span(class: "sr-only") { @sort.ascending? ? "sorted ascending" : "sorted descending" }
  end

  def table_body_data
    return {} unless @reorderable

    sortable_list_data(nil)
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
    return {} if @rsvp_filter == "all"

    { message: "No guests match this filter." }
  end

  def ungrouped_message = @reorderable ? UNGROUPED_MESSAGE : STATIC_UNGROUPED_MESSAGE

  def group_empty_message_args
    return {} if @rsvp_filter == "all"

    { empty_message: "No guests in this group match this filter." }
  end
end
