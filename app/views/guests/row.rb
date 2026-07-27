# frozen_string_literal: true

class Views::Guests::Row < Views::Base
  # status, icon, label, colors when this status is the active one.
  RSVP_OPTIONS = [
    [ "attending", "check", "Attending", "bg-success/10 text-success" ],
    [ "declined", "x-mark", "Declined", "bg-destructive/10 text-destructive" ],
    [ "no_reply", "minus", "No reply", "bg-muted text-muted-foreground" ]
  ].freeze

  def initialize(guest:)
    @guest = guest
  end

  def view_template
    TableRow(id: "guest-row-#{@guest.id}") do
      TableCell(class: "w-px align-top md:align-middle") { render_rsvp_control }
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
        div(class: "flex items-center justify-end gap-1 md:flex-nowrap md:gap-2") do
          Sheet do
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
            SheetContent(side: :right, class: "sm:max-w-lg") do
              SheetHeader do
                SheetTitle { "Edit Guest" }
              end
              SheetMiddle do
                render Views::Guests::Form.new(
                  guest: @guest,
                  categories: @guest.event.guest_categories,
                  sheet_mode: true,
                  form_id: "guest-edit-form-#{@guest.id}"
                )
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

  # Each option is its own submit button, so setting an RSVP is a plain form post —
  # no JS, and the button that is already active simply re-submits the same value.
  def render_rsvp_control
    Form(action: guest_path(@guest), method: :post,
         class: "inline-flex items-center gap-0.5 rounded-md border border-input p-0.5") do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")

      RSVP_OPTIONS.each do |status, icon, label, active_classes|
        active = @guest.rsvp_status == status
        button(
          type: :submit,
          name: "guest[rsvp_status]",
          value: status,
          title: button_title(status, label, active),
          aria: { label: label, pressed: active.to_s },
          class: [
            "flex size-6 items-center justify-center rounded transition-colors cursor-pointer",
            "focus-visible:outline-none focus-visible:ring-1 focus-visible:ring-ring",
            active ? active_classes : "text-muted-foreground/40 hover:bg-accent hover:text-foreground"
          ]
        ) { heroicon icon, variant: :outline, options: { class: "size-4" } }
      end
    end
  end

  def button_title(status, label, active)
    return label unless active && @guest.rsvp_at

    "#{label} · #{format_event_datetime(@guest.rsvp_at, zone: @guest.time_zone)}"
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
