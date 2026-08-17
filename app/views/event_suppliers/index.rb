# frozen_string_literal: true

class Views::EventSuppliers::Index < Views::Base
  def self.table_body_dom_id = "event-suppliers-table-body"

  def initialize(event_suppliers:, supplier_categories:, sort:)
    @event_suppliers     = event_suppliers
    @supplier_categories = supplier_categories
    @sort                = sort
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(title: "Suppliers", actions: method(:render_add_sheet)) do
      Table do
        TableHeader(class: "hidden md:table-header-group") do
          TableRow do
            sortable_head("Name", "name")
            sortable_head("Category", "category")
            sortable_head("Status", "status")
            sortable_head("Cost", "cost")
            TableHead(class: "w-px") do
              span(class: "sr-only") { "Actions" }
            end
          end
        end
        TableBody(id: self.class.table_body_dom_id) do
          if @event_suppliers.any?
            @event_suppliers.each do |event_supplier|
              render Views::EventSuppliers::Row.new(event_supplier: event_supplier)
            end
          else
            render Views::EventSuppliers::EmptyRow.new
          end
        end
      end
    end
  end

  private

  def sortable_head(label, column)
    render Views::Shared::SortableTableHead.new(
      label:  label,
      column: column,
      sort:   @sort,
      href:   sort_path(column)
    )
  end

  def sort_path(column)
    event_suppliers_path(sort: column, direction: @sort.next_direction_for(column))
  end

  def render_add_sheet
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
            form_id:             Views::EventSuppliers::Form.dom_id(EventSupplier.new)
          )
        end
      end
    end
  end
end
