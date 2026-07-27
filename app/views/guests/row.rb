# frozen_string_literal: true

class Views::Guests::Row < Views::Base
  def initialize(guest:)
    @guest = guest
  end

  def view_template
    TableRow(id: "guest-row-#{@guest.id}") do
      TableCell(class: "w-px align-top md:align-middle") { render_attendance_toggle }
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
          # The desktop tooltip lives on the checkbox title, which mobile can't hover.
          div(class: "text-muted-foreground") { checked_in_label } if @guest.attended?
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

  def render_attendance_toggle
    Form(action: guest_path(@guest), method: :post, data: { controller: "auto-submit" }) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")
      input(type: :hidden, name: "guest[attended]", value: "0")
      input(
        type: "checkbox",
        name: "guest[attended]",
        value: "1",
        checked: @guest.attended?,
        title: (checked_in_label if @guest.attended?),
        aria: { label: "Mark attended" },
        data: { action: "change->auto-submit#submit" },
        class: [
          "peer h-4 w-4 shrink-0 cursor-pointer rounded-sm border-input ring-offset-background accent-primary",
          "checked:bg-primary checked:border-primary",
          "focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
        ]
      )
    end
  end

  def checked_in_label
    "Checked in #{format_event_datetime(@guest.attended_at, zone: @guest.time_zone)}"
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
