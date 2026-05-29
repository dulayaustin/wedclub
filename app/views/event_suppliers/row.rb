# frozen_string_literal: true

class Views::EventSuppliers::Row < Views::Base
  def initialize(event_supplier:)
    @event_supplier = event_supplier
  end

  def view_template
    TableRow(id: "event-supplier-row-#{@event_supplier.id}") do
      TableCell do
        Link(href: event_supplier_path(@event_supplier), variant: :ghost) { @event_supplier.name }
      end
      TableCell { @event_supplier.supplier_category&.name }
      TableCell do
        Badge(variant: status_badge_variant) { @event_supplier.status.humanize }
      end
      TableCell do
        div do
          plain format_currency(@event_supplier.actual_cost, currency: @event_supplier.currency) if @event_supplier.actual_cost
        end
        terms = @event_supplier.payment_terms.to_a
        if terms.any?
          p(class: "text-xs text-muted-foreground mt-0.5") { "#{terms.size} payment #{'term'.pluralize(terms.size)}" }
        end
      end
      TableCell do
        div(class: "flex items-center gap-2") do
          Link(href: event_supplier_path(@event_supplier), variant: :ghost, size: :sm) { "View" }

          Sheet do
            SheetTrigger do
              Button(variant: :ghost, size: :sm) { "Edit" }
            end
            SheetContent(side: :right, class: "sm:max-w-lg") do
              SheetHeader do
                SheetTitle { "Edit Supplier" }
              end
              SheetMiddle do
                render Views::EventSuppliers::Form.new(
                  event_supplier:      @event_supplier,
                  supplier_categories: supplier_categories_for_edit,
                  sheet_mode:          true,
                  form_id:             "event-supplier-edit-form-#{@event_supplier.id}"
                )
              end
            end
          end

          if @event_supplier.status_prospective?
            Form(action: event_supplier_path(@event_supplier), method: :post) do
              input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
              input(type: :hidden, name: "_method", value: "patch")
              input(type: :hidden, name: "event_supplier[status]", value: "booked")
              Button(type: :submit, variant: :primary, size: :sm) { "Book" }
            end
          elsif @event_supplier.status_booked?
            AlertDialog do
              AlertDialogTrigger do
                Button(variant: :secondary, size: :sm) { "Cancel" }
              end
              AlertDialogContent do
                AlertDialogHeader do
                  AlertDialogTitle { "Cancel this booking?" }
                  AlertDialogDescription { "This marks #{@event_supplier.name} as cancelled." }
                end
                AlertDialogFooter do
                  AlertDialogCancel(size: :sm) { "Keep booking" }
                  Form(
                    action: event_supplier_path(@event_supplier),
                    method: :post,
                    data:   { action: "turbo:submit-end->ruby-ui--alert-dialog#dismiss" }
                  ) do
                    input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
                    input(type: :hidden, name: "_method", value: "patch")
                    input(type: :hidden, name: "event_supplier[status]", value: "cancelled")
                    Button(type: :submit, variant: :destructive, size: :sm) { "Cancel booking" }
                  end
                end
              end
            end
          end

          AlertDialog do
            AlertDialogTrigger do
              Button(variant: :destructive, size: :sm) { "Delete" }
            end
            AlertDialogContent do
              AlertDialogHeader do
                AlertDialogTitle { "Delete supplier?" }
                AlertDialogDescription do
                  plain("This will permanently delete \"#{@event_supplier.name}\". This action cannot be undone.")
                end
              end
              AlertDialogFooter do
                AlertDialogCancel(size: :sm) { "Cancel" }
                Form(
                  action: event_supplier_path(@event_supplier),
                  method: :post,
                  data:   { action: "turbo:submit-end->ruby-ui--alert-dialog#dismiss" }
                ) do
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

  def status_badge_variant
    case @event_supplier.status
    when "prospective" then :sky
    when "booked"      then :success
    when "cancelled"   then :destructive
    else :outline
    end
  end

  def supplier_categories_for_edit
    SupplierCategory.active.order(:name)
  end
end
