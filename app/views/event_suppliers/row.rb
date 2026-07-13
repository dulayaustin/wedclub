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
      TableCell { status_badge }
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
          Tooltip do
            TooltipTrigger do
              Link(href: event_supplier_path(@event_supplier), variant: :ghost, size: :sm, icon: true, aria: { label: "View" }) do
                heroicon "eye", variant: :outline, options: { class: "size-4" }
              end
            end
            TooltipContent { "View" }
          end

          unless @event_supplier.status_cancelled?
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
          end

          if @event_supplier.status_booked?
            Sheet do
              SheetTrigger do
                Tooltip do
                  TooltipTrigger do
                    Button(variant: :ghost, size: :sm, icon: true, class: "cursor-pointer", aria: { label: "Contract & Payment Terms" }) do
                      heroicon "document-text", variant: :outline, options: { class: "size-4" }
                    end
                  end
                  TooltipContent { "Contract & Payment Terms" }
                end
              end
              SheetContent(side: :right, class: "sm:max-w-lg") do
                SheetHeader do
                  SheetTitle { "Contract & Payment Terms" }
                end
                SheetMiddle do
                  render Views::Shared::ContractForm.new(
                    payable:      @event_supplier,
                    parent_param: "event_supplier",
                    form_url:     event_supplier_contract_path(@event_supplier),
                    form_id:      "event-supplier-contract-form-#{@event_supplier.id}"
                  )
                end
              end
            end
          end

          if @event_supplier.status_prospective?
            if @event_supplier.actual_cost.present?
              Form(action: event_supplier_path(@event_supplier), method: :post) do
                input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
                input(type: :hidden, name: "_method", value: "patch")
                input(type: :hidden, name: "event_supplier[status]", value: "booked")
                Button(type: :submit, size: :sm, class: "cursor-pointer bg-green-600 text-white shadow hover:bg-green-700") { "Book" }
              end
            else
              Tooltip do
                TooltipTrigger(class: "cursor-not-allowed") do
                  Button(type: :button, size: :sm, disabled: true, class: "bg-green-600 text-white shadow") { "Book" }
                end
                TooltipContent { "Add an Actual Cost before booking" }
              end
            end
          elsif @event_supplier.status_booked?
            AlertDialog do
              AlertDialogTrigger do
                Button(variant: :destructive, size: :sm, class: "cursor-pointer") { "Cancel" }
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

  def status_badge
    badge = -> { Badge(variant: status_badge_variant) { @event_supplier.status.humanize } }

    timestamp =
      if @event_supplier.status_booked?
        @event_supplier.booked_at
      elsif @event_supplier.status_cancelled?
        @event_supplier.cancelled_at
      end

    if timestamp
      Tooltip do
        TooltipTrigger { badge.call }
        TooltipContent { format_event_date(timestamp, zone: @event_supplier.time_zone) }
      end
    else
      badge.call
    end
  end

  def status_badge_variant
    case @event_supplier.status
    when "prospective" then :sky
    when "booked"      then :success
    when "cancelled"   then :destructive
    else :outline
    end
  end

  def supplier_categories_for_edit
    @event_supplier.event.supplier_categories.order(:name)
  end
end
