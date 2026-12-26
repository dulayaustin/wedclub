# frozen_string_literal: true

class Views::Guests::Row < Views::Base
  def self.dom_id(guest) = "guest-row-#{guest.id}"

  def self.plus_one_dom_id(guest) = "guest-plus-one-row-#{guest.id}"

  MENU_ITEM_CLASS = "flex w-full cursor-pointer select-none items-center gap-2 rounded-sm px-2 py-1.5 " \
                    "text-sm hover:bg-accent hover:text-accent-foreground aria-selected:bg-accent aria-selected:text-accent-foreground"
  MENU_ITEM_DATA = { ruby_ui__dropdown_menu_target: "menuItem" }.freeze

  # label is the stable accessible name; the tooltip shows `action` when the option is
  # not the current answer and `state` when it is.
  Option = Data.define(:status, :icon, :label, :action, :state, :active_classes)

  RSVP_OPTIONS = [
    Option.new(status: "attending", icon: "check", label: "Attending",
      action: "Mark as attending", state: "Attending",
      active_classes: "bg-success/10 text-success hover:bg-success/20 hover:text-success"),
    Option.new(status: "declined", icon: "x-mark", label: "Declined",
      action: "Mark as declined", state: "Declined",
      active_classes: "bg-destructive/10 text-destructive hover:bg-destructive/20 hover:text-destructive"),
    Option.new(status: "no_reply", icon: "minus", label: "No reply",
      action: "Clear reply", state: "No reply yet",
      active_classes: "bg-muted text-muted-foreground hover:bg-muted hover:text-muted-foreground")
  ].freeze

  PLUS_ONE_RSVP_OPTIONS = RSVP_OPTIONS.reject { |option| option.status == "no_reply" }.freeze

  def initialize(guest:, reorderable: false)
    @guest = guest
    @reorderable = reorderable
  end

  def view_template
    TableRow(id: self.class.dom_id(@guest), data: { id: @guest.id, search_highlight_target: "record" }, class: ("border-b-0" if @guest.allow_plus_one?)) do
      render_drag_handle
      TableCell(class: "w-px align-middle") { render_rsvp }
      TableCell(class: "align-top lg:align-middle") do
        div(class: "font-medium lg:font-normal") do
          span(data: { search_text: "" }) { @guest.first_name }
          span(class: "lg:hidden") do
            whitespace
            span(data: { search_text: "" }) { @guest.last_name }
          end
          render Views::Guests::LeaderMarker.new(guest: @guest)
          plus_one_badge
        end

        div(class: "lg:hidden mt-1 flex flex-wrap items-center gap-1") do
          age_group_badge
          guest_of_badge
          category_badge
          render Views::Guests::EntourageTagsFrame.new(guest: @guest, placement: "mobile")
        end
      end
      TableCell(class: "hidden lg:table-cell", data: { search_text: "" }) { @guest.last_name }
      TableCell(class: "hidden lg:table-cell") { age_group_badge }
      TableCell(class: "hidden lg:table-cell") { guest_of_badge }
      TableCell(class: "hidden lg:table-cell") { category_badge }
      TableCell(class: "hidden lg:table-cell") do
        render Views::Guests::EntourageTagsFrame.new(guest: @guest, placement: "desktop")
      end
      TableCell(class: "hidden lg:table-cell") { render Views::Guests::Priority.new(guest: @guest, placement: "desktop") }
      TableCell(class: "text-right align-top lg:align-middle") do
        div(class: "flex items-center justify-end gap-1") do
          div(class: "lg:hidden") { render Views::Guests::Priority.new(guest: @guest, placement: "mobile") }
          render_actions unless limited_access?
        end
      end
    end

    render_plus_one_row if @guest.allow_plus_one?
  end

  private

  def render_plus_one_row
    TableRow(
      id: self.class.plus_one_dom_id(@guest),
      data: { sortable_companion_of: @guest.id }
    ) do
      TableCell(class: "w-px")
      TableCell(class: "w-px align-middle") do
        div(class: [ "flex", limited_access? ? "justify-end" : "justify-start" ]) { render_plus_one_rsvp }
      end
      TableCell { render_plus_one_first_name }
      TableCell(class: "hidden lg:table-cell") { render_plus_one_last_name }
      5.times { TableCell(class: "hidden lg:table-cell") }
      TableCell
    end
  end

  def plus_one_marker
    Tooltip do
      TooltipTrigger do
        span(
          role: "img",
          aria: { label: "Plus one" },
          class: "inline-flex size-6 shrink-0 items-center justify-center text-muted-foreground"
        ) { heroicon "user-plus", variant: :outline, options: { class: "size-4" } }
      end
      TooltipContent { "Plus one of #{@guest.full_name}" }
    end
  end

  def render_plus_one_first_name
    if @guest.plus_one_full_name.present?
      span(class: "lg:hidden") { @guest.plus_one_full_name }
      span(class: "hidden lg:inline") { @guest.plus_one_first_name }
    elsif @guest.rsvp_no_reply?
      Skeleton(class: "h-4 w-24", aria: { hidden: "true" })
    end
  end

  def render_plus_one_last_name
    if @guest.plus_one_full_name.present?
      plain @guest.plus_one_last_name
    elsif @guest.rsvp_no_reply?
      Skeleton(class: "h-4 w-28", aria: { hidden: "true" })
    end
  end

  def render_plus_one_rsvp
    if limited_access?
      div(class: "flex items-center gap-0.5") do
        render_plus_one_rsvp_icon
        plus_one_marker
      end
    else
      div(class: "flex items-center") do
        @guest.plus_one_full_name.present? ? render_plus_one_rsvp_control : render_plus_one_rsvp_slots
        plus_one_marker
      end
    end
  end

  def render_plus_one_rsvp_slots
    div(class: "inline-flex items-center gap-0.5 rounded-md border border-transparent p-0.5") do
      PLUS_ONE_RSVP_OPTIONS.each do |option|
        span(class: "inline-flex size-6 items-center justify-center") do
          render_plus_one_rsvp_icon if plus_one_rsvp_option == option
        end
      end
    end
  end

  def render_plus_one_rsvp_icon
    return if plus_one_rsvp_option.status == "no_reply"

    span(
      role: "img",
      title: plus_one_rsvp_option.state,
      aria: { label: plus_one_rsvp_option.label },
      class: [ "inline-flex size-5 shrink-0 items-center justify-center rounded", plus_one_rsvp_option.active_classes ]
    ) { heroicon plus_one_rsvp_option.icon, variant: :outline, options: { class: "size-3.5" } }
  end

  def render_rsvp
    limited_access? ? render_rsvp_status : render_rsvp_control
  end

  def render_actions
    edit_sheet do
      delete_dialog do
        div(class: "hidden lg:flex items-center justify-end gap-2") do
          icon_trigger("pencil-square", "Edit")
          icon_delete_trigger
        end
        div(class: "lg:hidden") { actions_menu }
      end
    end
  end

  def actions_menu
    DropdownMenu(options: { strategy: "fixed", placement: "bottom-end" }) do
      DropdownMenuTrigger do
        Button(variant: :ghost, size: :sm, icon: true, aria: { label: "Actions" }) do
          heroicon "ellipsis-horizontal", variant: :outline, options: { class: "size-4" }
        end
      end
      DropdownMenuContent do
        menu_trigger("pencil-square", "Edit")
        DropdownMenuSeparator()
        menu_delete_trigger
      end
    end
  end

  def edit_sheet(&trigger)
    render Views::Shared::SheetFrame.new(
      frame_id: Views::Guests::Form.frame_id(@guest),
      src:      edit_guest_path(@guest),
      title:    "Edit Guest"
    ), &trigger
  end

  def icon_trigger(icon, label)
    SheetTrigger do
      Tooltip do
        TooltipTrigger do
          Button(variant: :ghost, size: :sm, icon: true, aria: { label: label }) do
            heroicon icon, variant: :outline, options: { class: "size-4" }
          end
        end
        TooltipContent { label }
      end
    end
  end

  def menu_trigger(icon, label)
    SheetTrigger(
      class: "block w-full",
      data:  { action: "click->ruby-ui--dropdown-menu#close" }
    ) do
      button(type: "button", role: "menuitem", class: MENU_ITEM_CLASS, data: MENU_ITEM_DATA) do
        heroicon icon, variant: :outline, options: { class: "size-4" }
        plain label
      end
    end
  end

  def delete_dialog(&triggers)
    AlertDialog(class: "block") do
      triggers.call
      AlertDialogContent do
        AlertDialogHeader do
          AlertDialogTitle { "Delete guest?" }
          AlertDialogDescription { "This will permanently delete #{@guest.first_name} #{@guest.last_name}. This action cannot be undone." }
        end
        AlertDialogFooter do
          AlertDialogCancel(size: :sm) { "Cancel" }
          Form(action: guest_path(@guest), method: :post,
               data: { action: "turbo:submit-end->ruby-ui--alert-dialog#dismiss" }) do
            input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
            input(type: :hidden, name: "_method", value: "delete")
            Button(type: :submit, variant: :destructive, size: :sm) { "Delete" }
          end
        end
      end
    end
  end

  def icon_delete_trigger
    AlertDialogTrigger do
      Tooltip do
        TooltipTrigger do
          Button(variant: :ghost, size: :sm, icon: true, class: "text-destructive hover:text-destructive", aria: { label: "Delete" }) do
            heroicon "trash", variant: :outline, options: { class: "size-4" }
          end
        end
        TooltipContent { "Delete" }
      end
    end
  end

  def menu_delete_trigger
    AlertDialogTrigger(
      class: "block w-full",
      data:  { action: "click->ruby-ui--dropdown-menu#close" }
    ) do
      button(type: "button", role: "menuitem", class: "#{MENU_ITEM_CLASS} text-destructive", data: MENU_ITEM_DATA) do
        heroicon "trash", variant: :outline, options: { class: "size-4" }
        plain "Delete"
      end
    end
  end

  def render_drag_handle
    TableCell(class: "w-px align-middle") do
      next unless @reorderable

      span(
        data: { sortable_handle: "" },
        aria: { label: "Reorder guest" },
        class: "inline-flex cursor-grab active:cursor-grabbing text-muted-foreground touch-none"
      ) do
        heroicon "bars-3", variant: :outline, options: { class: "size-4" }
      end
    end
  end

  # Each option is its own submit button, so setting an RSVP is a plain form post —
  # no JS, and the button that is already active simply re-submits the same value.
  def render_rsvp_control
    Form(action: guest_path(@guest), method: :post,
         class: "inline-flex items-center gap-0.5 rounded-md border border-input p-0.5") do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")

      RSVP_OPTIONS.each { |option| render_rsvp_button(option, guest: @guest, field: "rsvp_status") }
    end
  end

  def render_plus_one_rsvp_control
    Form(action: guest_path(@guest), method: :post,
         class: "inline-flex items-center gap-0.5 rounded-md border border-input p-0.5") do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")

      PLUS_ONE_RSVP_OPTIONS.each do |option|
        render_rsvp_button(
          option,
          guest: @guest.plus_one,
          field: "plus_one_rsvp_status",
          disabled: option.status == "attending" && !@guest.rsvp_attending?
        )
      end
    end
  end

  def render_rsvp_status
    option = RSVP_OPTIONS.find { |rsvp_option| rsvp_option.status == @guest.rsvp_status }

    Tooltip do
      TooltipTrigger do
        span(
          role: "img",
          aria: { label: option.label },
          class: [ "inline-flex size-8 items-center justify-center rounded-md border border-input", option.active_classes ]
        ) { heroicon option.icon, variant: :outline, options: { class: "size-4" } }
      end
      render_rsvp_tooltip(option, guest: @guest, active: true)
    end
  end

  def render_rsvp_button(option, guest:, field:, disabled: false)
    active = guest.rsvp_status == option.status

    Tooltip do
      TooltipTrigger do
        Button(
          type: :submit,
          variant: :ghost,
          size: :sm,
          icon: true,
          name: "guest[#{field}]",
          value: option.status,
          disabled: disabled,
          aria: { label: option.label, pressed: active.to_s },
          class: [
            "rounded",
            active ? option.active_classes : "text-muted-foreground/40 hover:bg-accent hover:text-foreground"
          ]
        ) { heroicon option.icon, variant: :outline, options: { class: "size-4" } }
      end
      render_rsvp_tooltip(option, guest: guest, active: active)
    end
  end

  def render_rsvp_tooltip(option, guest:, active:)
    TooltipContent(class: "px-2.5 py-1.5") do
      div(class: "text-xs font-medium") { active ? option.state : option.action }
      if active && guest.rsvp_at
        div(class: "text-xs text-muted-foreground") do
          "Replied #{format_event_datetime(guest.rsvp_at, zone: @guest.time_zone)}"
        end
      end
    end
  end

  def plus_one_rsvp_option
    status = @guest.plus_one&.rsvp_status || (@guest.replied? ? "declined" : "no_reply")
    RSVP_OPTIONS.find { |rsvp_option| rsvp_option.status == status }
  end

  def plus_one_badge
    return unless @guest.allow_plus_one?

    whitespace
    Tooltip(class: "inline-flex align-middle") do
      TooltipTrigger do
        Badge(variant: :primary, size: :sm, aria: { label: "Has a plus one" }) { "+1" }
      end
      TooltipContent { "Plus one: #{plus_one_rsvp_option.state}" }
    end
  end

  def age_group_badge
    Badge(variant: :outline) { @guest.age_group.humanize } if @guest.age_group
  end

  def guest_of_badge
    Badge(variant: :outline) { @guest.guest_of.humanize } if @guest.guest_of
  end

  def category_badge
    Badge(variant: :outline) { @guest.guest_category.name } if @guest.guest_category
  end
end
