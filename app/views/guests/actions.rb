# frozen_string_literal: true

class Views::Guests::Actions < Views::Base
  FILTERS = [
    [ "all", "All" ],
    [ "attending", "Attending" ],
    [ "declined", "Declined" ],
    [ "no_reply", "No reply" ]
  ].freeze

  def initialize(rsvp_filter: "all", rsvp_counts: {}, plus_one_counts: {}, query_params: {})
    @rsvp_filter = rsvp_filter
    @rsvp_counts = rsvp_counts
    @plus_one_counts = plus_one_counts
    @query_params = query_params
  end

  def view_template
    render_rsvp_filter
    return if limited_access?

    render_desktop_actions
    render_mobile_actions
  end

  private

  def render_rsvp_filter
    DropdownMenu(options: { placement: "bottom-end" }) do
      DropdownMenuTrigger do
        Button(variant: :outline, class: "gap-1.5") do
          heroicon "funnel", variant: :outline, options: { class: "size-4", aria: { hidden: "true" } }
          span(class: "sr-only sm:not-sr-only") { FILTERS.to_h.fetch(@rsvp_filter) }
          Badge(variant: :outline, size: :sm) { render_rsvp_count(@rsvp_filter, "trigger") }
          heroicon "chevron-down", variant: :outline, options: { class: "size-4 opacity-50", aria: { hidden: "true" } }
        end
      end
      DropdownMenuContent do
        FILTERS.each do |value, label|
          DropdownMenuItem(
            href:  filter_href(value),
            class: [ "gap-4", ("bg-accent" if value == @rsvp_filter) ],
            aria:  { current: ("true" if value == @rsvp_filter) }
          ) do
            span { label }
            render_rsvp_count(value, "menu")
          end
        end
      end
    end
  end

  def render_rsvp_count(filter, placement)
    render Views::Guests::RsvpCount.new(
      filter:         filter,
      count:          @rsvp_counts.fetch(filter, 0),
      plus_one_count: @plus_one_counts.fetch(filter, 0),
      placement:      placement
    )
  end

  def filter_href(value)
    guests_path(@query_params.merge(value == "all" ? {} : { rsvp: value }))
  end

  def render_desktop_actions
    div(class: "hidden lg:flex items-center gap-2") do
      add_group_sheet do
        SheetTrigger do
          Button(variant: :outline) { "Add Group" }
        end
      end

      add_guest_sheet do
        SheetTrigger do
          Button(variant: :primary) { "Add Guest" }
        end
      end
    end
  end

  def render_mobile_actions
    div(class: "lg:hidden") do
      DropdownMenu do
        DropdownMenuTrigger do
          Button(variant: :ghost, icon: true, aria: { label: "Guest list actions" }) do
            heroicon "ellipsis-vertical", variant: :outline, options: { class: "size-4" }
          end
        end
        DropdownMenuContent do
          add_group_sheet { menu_sheet_trigger("user-group", "Add Group") }
          add_guest_sheet { menu_sheet_trigger("plus", "Add Guest") }
        end
      end
    end
  end

  def add_group_sheet(&trigger)
    render(Views::Shared::SheetFrame.new(
      frame_id: Views::GuestGroups::Form.frame_id(GuestGroup.new),
      src:      new_guest_group_path,
      title:    "Add Group"
    )) { trigger.call }
  end

  def add_guest_sheet(&trigger)
    render(Views::Shared::SheetFrame.new(
      frame_id: Views::Guests::Form.frame_id(Guest.new),
      src:      new_guest_path,
      title:    "Add Guest"
    )) { trigger.call }
  end

  def menu_sheet_trigger(icon, label)
    SheetTrigger(
      class: "block w-full",
      data:  { action: "click->ruby-ui--sheet#open click->ruby-ui--dropdown-menu#close" }
    ) do
      button(
        type: "button",
        role: "menuitem",
        class: "flex w-full cursor-pointer select-none items-center gap-2 rounded-sm px-2 py-1.5 " \
               "text-sm hover:bg-accent hover:text-accent-foreground"
      ) do
        heroicon icon, variant: :outline, options: { class: "size-4" }
        plain label
      end
    end
  end
end
