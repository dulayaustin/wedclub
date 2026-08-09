# frozen_string_literal: true

class Views::EventSuppliers::Row < Views::Base
  def self.dom_id(event_supplier) = "event-supplier-row-#{event_supplier.id}"

  def initialize(event_supplier:)
    @event_supplier = event_supplier
  end

  def view_template
    TableRow(
      id:    self.class.dom_id(@event_supplier),
      class: "cursor-pointer",
      data:  {
        controller:         "row-link",
        action:             "click->row-link#navigate",
        row_link_url_value: event_supplier_path(@event_supplier)
      }
    ) do
      TableCell(class: "align-top md:align-middle") do
        div(class: "md:hidden flex items-center gap-1") { status_badge }

        Link(
          href:    event_supplier_path(@event_supplier),
          variant: :ghost,
          class:   "font-medium px-0 md:px-4 whitespace-normal md:whitespace-nowrap text-left"
        ) { @event_supplier.name }

        div(class: "md:hidden mt-1 space-y-1") do
          div(class: "text-muted-foreground") { category_name } if category_name
          cost_block
        end
      end
      TableCell(class: "hidden md:table-cell") { category_name }
      TableCell(class: "hidden md:table-cell") { status_badge }
      TableCell(class: "hidden md:table-cell") { cost_block }
      TableCell(class: "text-right align-top md:align-middle") do
        div(class: "flex items-center justify-end gap-1 md:flex-nowrap md:gap-2") do
          unless @event_supplier.status_cancelled?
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
                  SheetTitle { "Edit Supplier" }
                end
                SheetMiddle do
                  render Views::EventSuppliers::Form.new(
                    event_supplier:      @event_supplier,
                    supplier_categories: supplier_categories_for_edit,
                    sheet_mode:          true,
                    form_id:             Views::EventSuppliers::Form.dom_id(@event_supplier)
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
                    Button(variant: :ghost, size: :sm, icon: true, aria: { label: "Contract & Payment Terms" }) do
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
                    form_url:     event_supplier_contracts_path(@event_supplier),
                    form_id:      Views::Shared::ContractForm.dom_id(@event_supplier)
                  )
                end
              end
            end
          end

          Sheet do
            SheetTrigger do
              Tooltip do
                TooltipTrigger do
                  Button(variant: :ghost, size: :sm, icon: true, aria: { label: "Packages" }) do
                    heroicon "rectangle-stack", variant: :outline, options: { class: "size-4" }
                  end
                end
                TooltipContent { "Packages" }
              end
            end
            SheetContent(side: :right, class: "sm:max-w-lg") do
              SheetHeader do
                SheetTitle { "Packages" }
              end
              SheetMiddle do
                render Views::Shared::PackagesForm.new(
                  payable:      @event_supplier,
                  parent_param: "event_supplier",
                  form_url:     event_supplier_packages_path(@event_supplier),
                  form_id:      Views::Shared::PackagesForm.dom_id(@event_supplier)
                )
              end
            end
          end

          Sheet do
            SheetTrigger do
              Tooltip do
                TooltipTrigger do
                  Button(variant: :ghost, size: :sm, icon: true, aria: { label: "Contact Persons" }) do
                    heroicon "user-group", variant: :outline, options: { class: "size-4" }
                  end
                end
                TooltipContent { "Contact Persons" }
              end
            end
            SheetContent(side: :right, class: "sm:max-w-lg") do
              SheetHeader do
                SheetTitle { "Contact Persons" }
              end
              SheetMiddle do
                render Views::Shared::ContactPersonsList.new(
                  contactable: @event_supplier,
                  scope:       "event-supplier-contacts-#{@event_supplier.id}-row"
                )
              end
            end
          end

          if @event_supplier.status_prospective?
            if @event_supplier.actual_cost.present?
              Form(action: event_supplier_path(@event_supplier), method: :post) do
                input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
                input(type: :hidden, name: "_method", value: "patch")
                input(type: :hidden, name: "event_supplier[status]", value: "booked")
                Button(type: :submit, size: :sm, class: "bg-green-600 text-white shadow hover:bg-green-700") { "Book" }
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
                Button(variant: :destructive, size: :sm) { "Cancel" }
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
                  Button(variant: :ghost, size: :sm, icon: true, class: "text-destructive hover:text-destructive", aria: { label: "Delete" }) do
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

  def category_name
    @event_supplier.supplier_category&.name
  end

  def cost_block
    div do
      plain format_currency(@event_supplier.actual_cost, currency: @event_supplier.currency) if @event_supplier.actual_cost
    end
    terms = @event_supplier.payment_terms.to_a
    if terms.any?
      p(class: "text-xs text-muted-foreground mt-0.5") { "#{terms.size} payment #{'term'.pluralize(terms.size)}" }
    end
  end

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
