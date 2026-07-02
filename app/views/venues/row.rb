# frozen_string_literal: true

class Views::Venues::Row < Views::Base
  def initialize(venue:)
    @venue = venue
  end

  def view_template
    TableRow(id: "venue-row-#{@venue.id}") do
      TableCell do
        Link(href: venue_path(@venue), variant: :ghost) { @venue.name }
      end
      TableCell do
        Badge(variant: :outline) { @venue.venue_type.humanize }
      end
      TableCell { @venue.address&.city }
      TableCell { @venue.address&.country }
      TableCell do
        if current_account_owner?
          div(class: "flex items-center gap-2") do
            Sheet do
              SheetTrigger do
                Tooltip do
                  TooltipTrigger do
                    Button(variant: :ghost, size: :sm, icon: true, class: "cursor-pointer", aria: { label: "Edit" }) do
                      heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
                    end
                  end
                  TooltipContent { "Edit" }
                end
              end
              SheetContent(side: :right, class: "sm:max-w-lg") do
                SheetHeader do
                  SheetTitle { "Edit Venue" }
                end
                SheetMiddle do
                  render Views::Venues::Form.new(
                    venue: @venue,
                    sheet_mode: true,
                    form_id: "venue-edit-form-#{@venue.id}"
                  )
                end
              end
            end

            AlertDialog do
              AlertDialogTrigger do
                Tooltip do
                  TooltipTrigger do
                    Button(variant: :ghost, size: :sm, icon: true, class: "cursor-pointer text-destructive hover:text-destructive", aria: { label: "Delete" }) do
                      heroicon "trash", variant: :outline, options: { class: "size-4" }
                    end
                  end
                  TooltipContent { "Delete" }
                end
              end
              AlertDialogContent do
                AlertDialogHeader do
                  AlertDialogTitle { "Delete venue?" }
                  AlertDialogDescription { "This will permanently delete \"#{@venue.name}\". This action cannot be undone." }
                end
                AlertDialogFooter do
                  AlertDialogCancel(size: :sm) { "Cancel" }
                  Form(action: venue_path(@venue), method: :post,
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
  end
end
