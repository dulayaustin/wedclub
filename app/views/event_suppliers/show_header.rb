# frozen_string_literal: true

class Views::EventSuppliers::ShowHeader < Views::Base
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

      unless @event_supplier.status_cancelled?
        div(class: "flex items-center gap-2") do
          div(class: "hidden sm:flex items-center gap-2") do
            edit_sheet { button_trigger("pencil-square", "Edit", variant: :primary) }

            if @event_supplier.status_booked?
              contract_sheet { button_trigger("document-text", "Contract") }
            end

            packages_sheet { button_trigger("rectangle-stack", "Packages") }
            contacts_sheet { button_trigger("user-group", "Contact Persons") }
          end

          div(class: "sm:hidden") do
            DropdownMenu do
              DropdownMenuTrigger do
                Button(variant: :ghost, icon: true, aria: { label: "Actions" }) do
                  heroicon "ellipsis-vertical", variant: :outline, options: { class: "size-4" }
                end
              end
              DropdownMenuContent do
                edit_sheet { menu_trigger("pencil-square", "Edit") }

                if @event_supplier.status_booked?
                  contract_sheet { menu_trigger("document-text", "Contract & Payment Terms") }
                end

                packages_sheet { menu_trigger("rectangle-stack", "Packages") }
                contacts_sheet { menu_trigger("user-group", "Contact Persons") }
              end
            end
          end
        end
      end
    end
  end

  def self.dom_id(event_supplier) = "event-supplier-header-#{event_supplier.id}"

  private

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

  def button_trigger(icon, label, variant: :outline)
    SheetTrigger do
      Button(variant: variant, class: "gap-1.5") do
        heroicon icon, variant: :outline, options: { class: "size-4" }
        plain label
      end
    end
  end

  def menu_trigger(icon, label)
    SheetTrigger(
      class: "flex w-full cursor-pointer select-none items-center gap-2 rounded-sm px-2 py-1.5 text-sm hover:bg-accent hover:text-accent-foreground",
      data:  { action: "click->ruby-ui--sheet#open click->ruby-ui--dropdown-menu#close" }
    ) do
      heroicon icon, variant: :outline, options: { class: "size-4" }
      plain label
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
