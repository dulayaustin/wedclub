# frozen_string_literal: true

class Views::EventSuppliers::Index < Views::Base
  def self.table_body_dom_id = "event-suppliers-table-body"

  def initialize(event_suppliers:, sort:)
    @event_suppliers = event_suppliers
    @sort            = sort
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(title: "Suppliers", actions: (method(:render_add_sheet) unless limited_access?)) do
      Table do
        TableHeader(class: "hidden md:table-header-group") do
          TableRow do
            sortable_head("Name", "name")
            sortable_head("Category", "category")
            sortable_head("Status", "status")
            unless limited_access?
              sortable_head("Cost", "cost")
              TableHead(class: "w-px") do
                span(class: "sr-only") { "Actions" }
              end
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
    event_suppliers_path(@sort.next_query_params_for(column))
  end

  def render_add_sheet
    render Views::Shared::SheetFrame.new(
      frame_id: Views::EventSuppliers::Form.frame_id(EventSupplier.new),
      src:      new_event_supplier_path,
      title:    "Add Supplier"
    ) do
      SheetTrigger do
        Button(variant: :primary) { "Add Supplier" }
      end
    end
  end
end
