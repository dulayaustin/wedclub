# frozen_string_literal: true

class Views::Guests::Index < Views::Base
  include Views::Guests::SortableList

  UNGROUPED_MESSAGE = "No ungrouped guests. Drag a guest here to take it out of its group."
  STATIC_UNGROUPED_MESSAGE = "No ungrouped guests."

  def self.table_dom_id = "guests-table"

  def self.table_body_dom_id = "guests-table-body"

  def self.search_input_dom_id = "guest-search"

  def self.fully_loaded_table_selector = "body:not(:has(##{Views::Guests::NextPage.dom_id})) ##{table_dom_id}"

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

  def initialize(page:, categories:, guest_groups:, sort:, rsvp_filter: "all", search_query: "", rsvp_counts: {}, plus_one_counts: {}, reorderable: false)
    @page = page
    @categories = categories
    @guest_groups = guest_groups.to_a
    @sort = sort
    @rsvp_filter = rsvp_filter
    @search_query = search_query
    @rsvp_counts = rsvp_counts
    @plus_one_counts = plus_one_counts
    @reorderable = reorderable
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(title: "Guest List", actions: (method(:render_add_sheets) unless limited_access?)) do
      render_search
      render_filters

      div(class: "shrink-0") do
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
            render Views::Guests::Rows.new(guests: @page.guests_in(nil), reorderable: @reorderable)
            render Views::Guests::EmptyRow.new(**empty_row_args) if @page.guests.empty?
            render Views::GuestGroups::PlaceholderRow.new(message: ungrouped_message) if @guest_groups.any?
          end

          render Views::Guests::GroupSections.new(page: @page, reorderable: @reorderable, filtered: filtered?)
        end

        render Views::Guests::NextPage.new(page: @page, query_params: list_params) if @page.next_page?
      end
    end
  end

  private

  def render_add_sheets
    div(class: "flex items-center gap-2") do
      render_rsvp_page_sheet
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

  def render_rsvp_page_sheet
    render Views::Shared::SheetFrame.new(
      frame_id: Views::RsvpPages::Form.frame_id,
      src:      edit_rsvp_page_path,
      title:    "RSVP Page"
    ) do
      SheetTrigger do
        Button(variant: :outline, class: "gap-1.5", aria: { label: "RSVP Page" }) do
          heroicon "envelope-open", variant: :outline, options: { class: "size-4" }
          span(class: "hidden sm:inline") { "RSVP Page" }
        end
      end
    end
  end

  def render_search
    form(
      action: guests_path,
      method: "get",
      role:   "search",
      class:  "mb-3 max-w-sm",
      data:   {
        controller:                              "ruby-ui--data-table-search",
        "ruby-ui--data-table-search-delay-value": 200,
        action:                                  "input->ruby-ui--data-table-search#submit",
        turbo_action:                            "replace"
      }
    ) do
      div(class: "relative") do
        heroicon "magnifying-glass",
          variant: :outline,
          options: { class: "pointer-events-none absolute left-2.5 top-1/2 size-4 -translate-y-1/2 text-muted-foreground", aria: { hidden: "true" } }
        Input(
          type:         :search,
          id:           self.class.search_input_dom_id,
          name:         "q",
          value:        @search_query,
          placeholder:  "Search by first or last name",
          autocomplete: "off",
          class:        "pl-8",
          aria:         { label: "Search guests" },
          data:         { turbo_permanent: "" }
        )
      end
      @sort.to_query_params.merge(rsvp_param).each do |name, value|
        input(type: "hidden", name: name.to_s, value: value.to_s)
      end
    end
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
              plus_one_count: @plus_one_counts.fetch(value, 0)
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

  def list_params = @sort.to_explicit_query_params.merge(filter_params)

  def filter_href(value)
    guests_path(@sort.to_query_params.merge(value == "all" ? {} : { rsvp: value }).merge(search_param))
  end

  def filter_params = rsvp_param.merge(search_param)

  def rsvp_param = @rsvp_filter == "all" ? {} : { rsvp: @rsvp_filter }

  def search_param = @search_query.present? ? { q: @search_query } : {}

  def filtered? = filter_params.any?

  def empty_row_args
    return { message: "No guests match your search." } if @search_query.present?
    return {} if @rsvp_filter == "all"

    { message: "No guests match this filter." }
  end

  def ungrouped_message = @reorderable ? UNGROUPED_MESSAGE : STATIC_UNGROUPED_MESSAGE
end
