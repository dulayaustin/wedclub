# frozen_string_literal: true

class Views::SupplierCategories::Row < Views::Base
  def initialize(supplier_category:)
    @supplier_category = supplier_category
  end

  def view_template
    TableRow(id: "supplier-category-row-#{@supplier_category.id}") do
      TableCell { @supplier_category.name }
      TableCell do
        Badge(variant: badge_variant) { @supplier_category.status.humanize }
      end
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
                  SheetTitle { "Edit Supplier Category" }
                end
                SheetMiddle do
                  render Views::SupplierCategories::Form.new(
                    supplier_category: @supplier_category,
                    sheet_mode: true,
                    form_id: "supplier-category-edit-form-#{@supplier_category.id}"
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
                  AlertDialogTitle { "Delete supplier category?" }
                  AlertDialogDescription { "This will permanently delete \"#{@supplier_category.name}\". This action cannot be undone." }
                end
                AlertDialogFooter do
                  AlertDialogCancel(size: :sm) { "Cancel" }
                  Form(action: supplier_category_path(@supplier_category), method: :post,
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

  private

  def badge_variant
    case @supplier_category.status
    when "active"   then :default
    when "inactive" then :outline
    when "deleted"  then :destructive
    else :outline
    end
  end
end
