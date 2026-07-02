# frozen_string_literal: true

class Views::SupplierCategories::Index < Views::Base
  def initialize(supplier_categories:)
    @supplier_categories = supplier_categories
  end

  def view_template
    render Views::Layouts::Sidebar::Account.new do
      div(class: "flex items-center justify-between mb-6") do
        Heading(level: 1) { "Supplier Categories" }

        if current_account_owner?
          Sheet do
            SheetTrigger do
              Button(variant: :primary) { "Add Category" }
            end
            SheetContent(side: :right, class: "sm:max-w-lg") do
              SheetHeader do
                SheetTitle { "Add Supplier Category" }
              end
              SheetMiddle do
                render Views::SupplierCategories::Form.new(
                  supplier_category: SupplierCategory.new,
                  sheet_mode: true,
                  form_id: "supplier-category-add-form"
                )
              end
            end
          end
        end
      end

      Table do
        TableHeader do
          TableRow do
            TableHead { "Name" }
            TableHead { "Status" }
            TableHead { "Actions" }
          end
        end
        TableBody(id: "supplier-categories-table-body") do
          if @supplier_categories.any?
            @supplier_categories.each do |supplier_category|
              render Views::SupplierCategories::Row.new(supplier_category: supplier_category)
            end
          else
            render Views::SupplierCategories::EmptyRow.new
          end
        end
      end
    end
  end
end
