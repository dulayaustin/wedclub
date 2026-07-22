# frozen_string_literal: true

class Views::EventSuppliers::Index < Views::Base
  def initialize(event_suppliers:, supplier_categories:)
    @event_suppliers     = event_suppliers
    @supplier_categories = supplier_categories
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new do
      div(class: "flex items-center justify-between mb-6") do
        Heading(level: 1) { "Suppliers" }

        Sheet do
          SheetTrigger do
            Button(variant: :primary) { "Add Supplier" }
          end
          SheetContent(side: :right, class: "sm:max-w-lg") do
            SheetHeader do
              SheetTitle { "Add Supplier" }
            end
            SheetMiddle do
              render Views::EventSuppliers::Form.new(
                event_supplier:      EventSupplier.new,
                supplier_categories: @supplier_categories,
                sheet_mode:          true,
                form_id:             "event-supplier-add-form"
              )
            end
          end
        end
      end

      Table do
        TableHeader(class: "hidden md:table-header-group") do
          TableRow do
            TableHead { "Name" }
            TableHead { "Category" }
            TableHead { "Status" }
            TableHead { "Cost" }
            TableHead(class: "w-px") do
              span(class: "sr-only") { "Actions" }
            end
          end
        end
        TableBody(id: "event-suppliers-table-body") do
          if @event_suppliers.any?
            @event_suppliers.each do |es|
              render Views::EventSuppliers::Row.new(event_supplier: es)
            end
          else
            render Views::EventSuppliers::EmptyRow.new
          end
        end
      end
    end
  end
end
