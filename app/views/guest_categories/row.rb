# frozen_string_literal: true

class Views::GuestCategories::Row < Views::Base
  def self.dom_id(guest_category) = "guest-category-row-#{guest_category.id}"

  def initialize(guest_category:)
    @guest_category = guest_category
  end

  def view_template
    TableRow(id: self.class.dom_id(@guest_category)) do
      TableCell { @guest_category.name }
      TableCell { "#{guests_count} #{"guest".pluralize(guests_count)}" }
      TableCell(class: "text-right") do
        div(class: "flex items-center justify-end gap-2") do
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
                SheetTitle { "Edit Guest Category" }
              end
              SheetMiddle do
                render Views::GuestCategories::Form.new(
                  guest_category: @guest_category,
                  sheet_mode: true,
                  form_id: Views::GuestCategories::Form.dom_id(@guest_category)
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
                AlertDialogTitle { "Delete guest category?" }
                AlertDialogDescription { delete_warning }
              end
              AlertDialogFooter do
                AlertDialogCancel(size: :sm) { "Cancel" }
                Form(action: guest_category_path(@guest_category), method: :post,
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

  def guests_count
    @guests_count ||= @guest_category.guests.size
  end

  def delete_warning
    warning = "This will permanently delete \"#{@guest_category.name}\"."
    warning += " #{guests_count} #{"guest".pluralize(guests_count)} will become uncategorized." if guests_count.positive?
    warning + " This action cannot be undone."
  end
end
