# frozen_string_literal: true

class Views::Guests::Row < Views::Base
  def self.dom_id(guest) = "guest-row-#{guest.id}"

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

  def initialize(guest:, reorderable: false)
    @guest = guest
    @reorderable = reorderable
  end

  def view_template
    TableRow(id: self.class.dom_id(@guest), data: { id: @guest.id }) do
      render_drag_handle
      TableCell(class: "w-px align-middle") { render_rsvp }
      TableCell(class: "align-top lg:align-middle") do
        div(class: "font-medium lg:font-normal") do
          plain @guest.first_name
          span(class: "lg:hidden") { " #{@guest.last_name}" }
        end

        div(class: "lg:hidden mt-1 space-y-1") do
          div(class: "flex flex-wrap items-center gap-1") do
            age_group_badge
            guest_of_badge
          end
          div(class: "text-muted-foreground") { category_name } if category_name
          entourage_tag_badges
        end
      end
      TableCell(class: "hidden lg:table-cell") { @guest.last_name }
      TableCell(class: "hidden lg:table-cell") { age_group_badge }
      TableCell(class: "hidden lg:table-cell") { guest_of_badge }
      TableCell(class: "hidden lg:table-cell") { category_name }
      TableCell(class: "hidden lg:table-cell") { entourage_tag_badges }
      TableCell(class: "text-right align-top lg:align-middle") do
        next if limited_access?

        render_actions
      end
    end
  end

  private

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

      RSVP_OPTIONS.each { |option| render_rsvp_button(option) }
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
      render_rsvp_tooltip(option, active: true)
    end
  end

  def render_rsvp_button(option)
    active = @guest.rsvp_status == option.status

    Tooltip do
      TooltipTrigger do
        Button(
          type: :submit,
          variant: :ghost,
          size: :sm,
          icon: true,
          name: "guest[rsvp_status]",
          value: option.status,
          aria: { label: option.label, pressed: active.to_s },
          class: [
            "rounded",
            active ? option.active_classes : "text-muted-foreground/40 hover:bg-accent hover:text-foreground"
          ]
        ) { heroicon option.icon, variant: :outline, options: { class: "size-4" } }
      end
      render_rsvp_tooltip(option, active: active)
    end
  end

  def render_rsvp_tooltip(option, active:)
    TooltipContent(class: "px-2.5 py-1.5") do
      div(class: "text-xs font-medium") { active ? option.state : option.action }
      if active && @guest.rsvp_at
        div(class: "text-xs text-muted-foreground") do
          "Replied #{format_event_datetime(@guest.rsvp_at, zone: @guest.time_zone)}"
        end
      end
    end
  end

  def age_group_badge
    Badge(variant: :outline) { @guest.age_group.humanize } if @guest.age_group
  end

  def guest_of_badge
    Badge(variant: :outline) { @guest.guest_of.humanize } if @guest.guest_of
  end

  def category_name
    @guest.guest_category&.name
  end

  def entourage_tag_badges
    return if sorted_entourage_tags.empty?

    div(class: "flex flex-wrap gap-1") do
      sorted_entourage_tags.each do |entourage_tag|
        Badge(variant: :secondary) { entourage_tag.name }
      end
    end
  end

  def sorted_entourage_tags
    @sorted_entourage_tags ||= @guest.entourage_tags.sort_by(&:id)
  end
end
