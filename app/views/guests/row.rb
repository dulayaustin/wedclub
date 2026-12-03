# frozen_string_literal: true

class Views::Guests::Row < Views::Base
  def self.dom_id(guest) = "guest-row-#{guest.id}"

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
      TableCell(class: "w-px align-top md:align-middle") { limited_access? ? render_rsvp_status : render_rsvp_control }
      TableCell(class: "align-top md:align-middle") do
        div(class: "font-medium md:font-normal") do
          plain @guest.first_name
          span(class: "md:hidden") { " #{@guest.last_name}" }
        end

        div(class: "md:hidden mt-1 space-y-1") do
          div(class: "flex flex-wrap items-center gap-1") do
            age_group_badge
            guest_of_badge
          end
          div(class: "text-muted-foreground") { category_name } if category_name
          # The desktop tooltip lives on the button title, which mobile can't hover.
          div(class: "text-muted-foreground") { replied_label } if @guest.replied?
        end
      end
      TableCell(class: "hidden md:table-cell") { @guest.last_name }
      TableCell(class: "hidden md:table-cell") { age_group_badge }
      TableCell(class: "hidden md:table-cell") { guest_of_badge }
      TableCell(class: "hidden md:table-cell") { category_name }
      TableCell(class: "text-right align-top md:align-middle") do
        next if limited_access?

        div(class: "flex items-center justify-end gap-1 md:flex-nowrap md:gap-2") do
          render Views::Shared::SheetFrame.new(
            frame_id: Views::Guests::Form.frame_id(@guest),
            src:      edit_guest_path(@guest),
            title:    "Edit Guest"
          ) do
            SheetTrigger do
              Tooltip do
                TooltipTrigger do
                  Button(variant: :ghost, size: :sm, icon: true, aria: { label: "Edit" }) do
                    heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
                  end
                end
                TooltipContent { "Edit" }
              end
            end
          end

          AlertDialog do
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
      end
    end
  end

  private

  def render_drag_handle
    TableCell(class: "w-px align-top md:align-middle") do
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

  def replied_label
    "#{@guest.rsvp_status.humanize} · #{format_event_datetime(@guest.rsvp_at, zone: @guest.time_zone)}"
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
end
