# frozen_string_literal: true

class Views::EventSuppliers::ShowHeader < Views::Base
  MENU_ITEM_CLASS = "flex w-full cursor-pointer select-none items-center gap-2 rounded-sm px-2 py-1.5 " \
                    "text-sm hover:bg-accent hover:text-accent-foreground"

  def initialize(event_supplier:)
    @event_supplier = event_supplier
  end

  def view_template
    div(id: self.class.dom_id(@event_supplier), class: "flex items-start justify-between gap-3") do
      div(class: "flex flex-wrap items-center gap-3 min-w-0") do
        Heading(level: 1) { @event_supplier.name }
        Badge(variant: :outline) { @event_supplier.supplier_category.name } if @event_supplier.supplier_category
        Badge(variant: status_badge_variant) { @event_supplier.status.humanize }
      end

      unless limited_access?
        div(class: "flex items-center gap-2") do
          book_action if @event_supplier.status_prospective?
          contract_action if @event_supplier.status_booked?
          actions_menu
        end
      end
    end
  end

  def self.dom_id(event_supplier) = "event-supplier-header-#{event_supplier.id}"

  private

  def actions_menu
    DropdownMenu do
      DropdownMenuTrigger do
        Button(variant: :ghost, icon: true, aria: { label: "Actions" }) do
          heroicon "ellipsis-vertical", variant: :outline, options: { class: "size-4" }
        end
      end
      DropdownMenuContent do
        unless @event_supplier.status_cancelled?
          edit_sheet { menu_trigger("pencil-square", "Edit") }

          if @event_supplier.status_booked?
            div(class: "md:hidden") do
              contract_sheet { menu_trigger("document-text", "Contract & Payment Terms") }
            end
          end

          packages_sheet { menu_trigger("rectangle-stack", "Packages") }
          contacts_sheet { menu_trigger("user-group", "Contact Persons") }

          DropdownMenuSeparator()

          cancel_dialog if @event_supplier.status_booked?
        end

        delete_dialog unless @event_supplier.status_booked?
      end
    end
  end

  def edit_sheet(&trigger)
    render Views::Shared::SheetFrame.new(
      frame_id: Views::EventSuppliers::Form.frame_id(@event_supplier),
      src:      edit_event_supplier_path(@event_supplier),
      title:    "Edit Supplier"
    ), &trigger
  end

  def contract_sheet(&trigger)
    render Views::Shared::SheetFrame.new(
      frame_id: Views::Shared::ContractForm.frame_id(@event_supplier),
      src:      event_supplier_contracts_path(@event_supplier),
      title:    "Contract & Payment Terms"
    ), &trigger
  end

  def packages_sheet(&trigger)
    render Views::Shared::SheetFrame.new(
      frame_id: Views::Shared::PackagesForm.frame_id(@event_supplier),
      src:      event_supplier_packages_path(@event_supplier),
      title:    "Packages"
    ), &trigger
  end

  def contacts_sheet(&trigger)
    render Views::Shared::SheetFrame.new(
      frame_id: Views::Shared::ContactPersonsList.frame_id(@event_supplier),
      src:      event_supplier_contact_persons_path(@event_supplier),
      title:    "Contact Persons"
    ), &trigger
  end

  def menu_trigger(icon, label)
    SheetTrigger(
      class: "block w-full",
      data:  { action: "click->ruby-ui--dropdown-menu#close" }
    ) do
      button(type: "button", role: "menuitem", class: MENU_ITEM_CLASS) do
        heroicon icon, variant: :outline, options: { class: "size-4" }
        plain label
      end
    end
  end

  def contract_action
    div(class: "hidden md:block") do
      contract_sheet do
        SheetTrigger do
          Button(variant: :outline) do
            heroicon "document-text", variant: :outline, options: { class: "size-4" }
            plain "Contract & Payment Terms"
          end
        end
      end
    end
  end

  def book_action
    if @event_supplier.actual_cost.present?
      status_form("booked") do
        Button(type: :submit, variant: :success) { "Book" }
      end
    else
      Tooltip do
        TooltipTrigger(class: "cursor-not-allowed") do
          Button(variant: :success, disabled: true) { "Book" }
        end
        TooltipContent { "Add an Actual Cost before booking" }
      end
    end
  end

  def cancel_dialog
    AlertDialog(class: "block w-full") do
      AlertDialogTrigger(
        class: "block w-full",
        data:  { action: "click->ruby-ui--dropdown-menu#close" }
      ) do
        button(type: "button", role: "menuitem", class: "#{MENU_ITEM_CLASS} text-destructive") do
          heroicon "x-circle", variant: :outline, options: { class: "size-4" }
          plain "Cancel Booking"
        end
      end
      AlertDialogContent do
        AlertDialogHeader do
          AlertDialogTitle { "Cancel this booking?" }
          AlertDialogDescription { "This marks #{@event_supplier.name} as cancelled." }
        end
        AlertDialogFooter do
          AlertDialogCancel(size: :sm) { "Keep booking" }
          status_form("cancelled", data: { action: "turbo:submit-end->ruby-ui--alert-dialog#dismiss" }) do
            Button(type: :submit, variant: :destructive, size: :sm) { "Cancel booking" }
          end
        end
      end
    end
  end

  def delete_dialog
    AlertDialog(class: "block w-full") do
      AlertDialogTrigger(
        class: "block w-full",
        data:  { action: "click->ruby-ui--dropdown-menu#close" }
      ) do
        button(type: "button", role: "menuitem", class: "#{MENU_ITEM_CLASS} text-destructive") do
          heroicon "trash", variant: :outline, options: { class: "size-4" }
          plain "Delete"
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
            input(type: :hidden, name: "return_to", value: "index", autocomplete: "off")
            Button(type: :submit, variant: :destructive, size: :sm) { "Delete" }
          end
        end
      end
    end
  end

  def status_form(status, **attrs, &block)
    Form(action: event_supplier_path(@event_supplier), method: :post, **attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")
      input(type: :hidden, name: "event_supplier[status]", value: status)
      block.call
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
end
