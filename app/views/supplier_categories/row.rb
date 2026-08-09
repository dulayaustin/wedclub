# frozen_string_literal: true

class Views::SupplierCategories::Row < Views::Base
  def self.dom_id(supplier_category) = "supplier-category-row-#{supplier_category.id}"

  def initialize(supplier_category:)
    @supplier_category = supplier_category
  end

  def view_template
    TableRow(id: self.class.dom_id(@supplier_category)) do
      TableCell { @supplier_category.name }
      TableCell { "#{suppliers_count} #{"supplier".pluralize(suppliers_count)}" }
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
                SheetTitle { "Edit Supplier Category" }
              end
              SheetMiddle do
                render Views::SupplierCategories::Form.new(
                  supplier_category: @supplier_category,
                  sheet_mode: true,
                  form_id: Views::SupplierCategories::Form.dom_id(@supplier_category)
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
                AlertDialogTitle { "Delete supplier category?" }
                AlertDialogDescription { delete_warning }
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

  private

  def suppliers_count
    @suppliers_count ||= @supplier_category.event_suppliers.size
  end

  def delete_warning
    warning = "This will permanently delete \"#{@supplier_category.name}\"."
    warning += " #{suppliers_count} #{"supplier".pluralize(suppliers_count)} will become uncategorized." if suppliers_count.positive?
    warning + " This action cannot be undone."
  end
end
