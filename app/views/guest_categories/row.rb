# frozen_string_literal: true

class Views::GuestCategories::Row < Views::Base
  def initialize(guest_category:)
    @guest_category = guest_category
  end

  def view_template
    TableRow(id: "guest-category-row-#{@guest_category.id}") do
      TableCell { @guest_category.name }
      TableCell do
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
                SheetTitle { "Edit Category" }
              end
              SheetMiddle do
                render Views::GuestCategories::Form.new(
                  guest_category: @guest_category,
                  sheet_mode: true,
                  form_id: "guest-category-edit-form-#{@guest_category.id}"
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
                AlertDialogTitle { "Delete category?" }
                AlertDialogDescription { "This will permanently delete \"#{@guest_category.name}\"." }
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
end
