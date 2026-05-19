# frozen_string_literal: true

class Views::EventSuppliers::ShowContent < Views::Base
  def initialize(event_supplier:)
    @event_supplier = event_supplier
  end

  def view_template
    div(id: "event-supplier-show-content-#{@event_supplier.id}") do
      div(class: "flex items-center justify-between mb-6") do
        div(class: "flex items-center gap-3") do
          Heading(level: 1) { @event_supplier.name }
          Badge(variant: status_badge_variant) { @event_supplier.status.humanize }
        end
        div(class: "flex items-center gap-2") do
          Sheet do
            SheetTrigger do
              Button(variant: :outline) { "Edit" }
            end
            SheetContent(side: :right, class: "sm:max-w-lg") do
              SheetHeader do
                SheetTitle { "Edit Supplier" }
              end
              SheetMiddle do
                render Views::EventSuppliers::Form.new(
                  event_supplier:      @event_supplier,
                  supplier_categories: SupplierCategory.active.order(:name),
                  sheet_mode:          true,
                  form_id:             "event-supplier-edit-form-#{@event_supplier.id}"
                )
              end
            end
          end
          Link(href: event_suppliers_path, variant: :ghost) { "Back" }
        end
      end

      div(class: "space-y-6") do
        div(class: "grid grid-cols-2 gap-4") do
          detail_item("Category") { @event_supplier.supplier_category&.name || "—" }
          detail_item("Actual Cost") do
            @event_supplier.actual_cost ? "$#{'%.2f' % @event_supplier.actual_cost}" : "—"
          end
          if @event_supplier.status_booked?
            detail_item("Booked At") { @event_supplier.booked_at&.strftime("%b %-d, %Y %-l:%M %p") }
          end
          if @event_supplier.status_cancelled?
            detail_item("Cancelled At") { @event_supplier.cancelled_at&.strftime("%b %-d, %Y %-l:%M %p") }
          end
        end

        if @event_supplier.contract.attached?
          div do
            p(class: "text-sm font-medium text-muted-foreground mb-1") { "Contract" }
            a(
              href:   rails_blob_path(@event_supplier.contract, disposition: :attachment),
              target: "_blank",
              class:  "text-sm underline hover:text-foreground"
            ) { @event_supplier.contract.filename.to_s }
          end
        end

        if @event_supplier.packages.attached?
          div do
            p(class: "text-sm font-medium text-muted-foreground mb-1") { "Packages" }
            div(class: "space-y-1") do
              @event_supplier.packages.each do |pkg|
                div do
                  a(
                    href:   rails_blob_path(pkg, disposition: :attachment),
                    target: "_blank",
                    class:  "text-sm underline hover:text-foreground"
                  ) { pkg.filename.to_s }
                end
              end
            end
          end
        end

        terms = @event_supplier.payment_terms.to_a
        if terms.any?
          div do
            p(class: "text-sm font-medium text-muted-foreground mb-2") { "Payment Terms" }
            Table do
              TableHeader do
                TableRow do
                  TableHead { "Description" }
                  TableHead { "Amount" }
                  TableHead { "Due" }
                end
              end
              TableBody do
                terms.each do |term|
                  TableRow do
                    TableCell { term.description.presence || "—" }
                    TableCell { format_amount(term) }
                    TableCell { term.due_date&.strftime("%b %-d, %Y") || "—" }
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

  def format_amount(term)
    abs = term.absolute_amount
    formatted_abs = abs ? "$#{'%.2f' % abs}" : "—"
    if term.amount_type_percentage?
      "#{formatted_abs} (#{term.amount_value}%)"
    else
      formatted_abs
    end
  end

  def status_badge_variant
    case @event_supplier.status
    when "prospective" then :outline
    when "booked"      then :default
    when "cancelled"   then :destructive
    else :outline
    end
  end

  def detail_item(label, &block)
    div do
      p(class: "text-sm font-medium text-muted-foreground") { label }
      p(class: "text-sm mt-0.5") { yield }
    end
  end
end
