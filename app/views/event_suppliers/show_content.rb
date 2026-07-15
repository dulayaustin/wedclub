# frozen_string_literal: true

class Views::EventSuppliers::ShowContent < Views::Base
  def initialize(event_supplier:)
    @event_supplier = event_supplier
  end

  def view_template
    div(id: "event-supplier-show-content-#{@event_supplier.id}") do
      div(class: "mb-6 flex items-start justify-between gap-3") do
        div(class: "flex flex-wrap items-center gap-3") do
          Heading(level: 1) { @event_supplier.name }
          Badge(variant: :outline) { @event_supplier.supplier_category.name } if @event_supplier.supplier_category
          Badge(variant: status_badge_variant) { @event_supplier.status.humanize }
        end

        unless @event_supplier.status_cancelled?
          div(class: "flex items-center gap-2") do
            div(class: "hidden sm:flex items-center gap-2") do
              edit_sheet(form_id: "event-supplier-edit-form-#{@event_supplier.id}-desktop") do
                SheetTrigger do
                  Button(class: "gap-1.5") do
                    heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
                    plain "Edit"
                  end
                end
              end

              if @event_supplier.status_booked?
                contract_sheet(form_id: "event-supplier-contract-form-#{@event_supplier.id}-desktop") do
                  SheetTrigger do
                    Button(variant: :outline, class: "gap-1.5") do
                      heroicon "document-text", variant: :outline, options: { class: "size-4" }
                      plain "Contract"
                    end
                  end
                end
              end
            end

            div(class: "sm:hidden") do
              DropdownMenu do
                DropdownMenuTrigger do
                  Button(variant: :ghost, icon: true, aria: { label: "Actions" }) do
                    heroicon "ellipsis-vertical", variant: :outline, options: { class: "size-4" }
                  end
                end
                DropdownMenuContent do
                  edit_sheet(form_id: "event-supplier-edit-form-#{@event_supplier.id}-mobile") do
                    menu_sheet_trigger("pencil-square") { "Edit" }
                  end

                  if @event_supplier.status_booked?
                    contract_sheet(form_id: "event-supplier-contract-form-#{@event_supplier.id}-mobile") do
                      menu_sheet_trigger("document-text") { "Contract & Payment Terms" }
                    end
                  end
                end
              end
            end
          end
        end
      end

      div(class: "space-y-6") do
        div(class: "grid grid-cols-1 lg:grid-cols-3 gap-6") do
          div(class: "lg:col-span-2 space-y-6") do
            Card do
              CardHeader do
                CardTitle { "Supplier Details" }
              end
              CardContent do
                div(class: "grid grid-cols-2 gap-x-4 gap-y-5") do
                  detail_item("Website", icon: "globe-alt") do
                    if @event_supplier.website.present?
                      a(href: website_href, target: "_blank", rel: "noopener", class: "underline hover:text-foreground") { @event_supplier.website }
                    else
                      "—"
                    end
                  end
                  detail_item("Actual Cost", icon: "banknotes") do
                    format_currency(@event_supplier.actual_cost, currency: @event_supplier.currency).presence || "—"
                  end
                  if @event_supplier.status_booked?
                    detail_item("Booked At", icon: "check-circle") { format_event_date(@event_supplier.booked_at, zone: @event_supplier.time_zone) }
                  end
                  if @event_supplier.status_cancelled?
                    detail_item("Cancelled At", icon: "x-circle") { format_event_date(@event_supplier.cancelled_at, zone: @event_supplier.time_zone) }
                  end
                  detail_item("Notes", icon: "document-text", wrapper_class: "col-span-2", value_class: "text-base whitespace-pre-line") { @event_supplier.notes.presence || "—" }
                end
              end
            end

            unless @event_supplier.status_prospective?
              render Views::Shared::PaymentsSection.new(
                payable:    @event_supplier,
                manageable: @event_supplier.status_booked?
              )
            end
          end

          div(class: "space-y-6") do
            render Views::Shared::ContactsList.new(contactable: @event_supplier)
          end
        end

        if @event_supplier.contract.attached? || @event_supplier.packages.attached?
          Card do
            CardHeader do
              CardTitle { "Attachments" }
            end
            CardContent do
              div(class: "grid divide-y md:grid-cols-2 md:divide-x md:divide-y-0") do
                if @event_supplier.contract.attached?
                  div(class: "pb-6 md:pb-0 md:pr-6") do
                    render Views::Shared::AttachmentPreview.new(attachment: @event_supplier.contract, label: "Contract")
                  end
                end

                if @event_supplier.packages.attached?
                  div(class: "pt-6 md:pt-0 md:pl-6") do
                    p(class: "text-base font-semibold mb-1") { "Packages" }
                    div(class: "space-y-4") do
                      @event_supplier.packages.each do |pkg|
                        render Views::Shared::AttachmentPreview.new(attachment: pkg)
                      end
                    end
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

  def edit_sheet(form_id:, &trigger)
    Sheet do
      trigger.call
      SheetContent(side: :right, class: "sm:max-w-lg") do
        SheetHeader do
          SheetTitle { "Edit Supplier" }
        end
        SheetMiddle do
          render Views::EventSuppliers::Form.new(
            event_supplier:      @event_supplier,
            supplier_categories: @event_supplier.event.supplier_categories.order(:name),
            sheet_mode:          true,
            form_id:             form_id
          )
        end
      end
    end
  end

  def contract_sheet(form_id:, &trigger)
    Sheet do
      trigger.call
      SheetContent(side: :right, class: "sm:max-w-lg") do
        SheetHeader do
          SheetTitle { "Contract & Payment Terms" }
        end
        SheetMiddle do
          render Views::Shared::ContractForm.new(
            payable:      @event_supplier,
            parent_param: "event_supplier",
            form_url:     event_supplier_contract_path(@event_supplier),
            form_id:      form_id
          )
        end
      end
    end
  end

  # Sheet trigger styled as a dropdown-menu row (opens the sheet and closes the menu).
  def menu_sheet_trigger(icon, &label)
    SheetTrigger(
      class: "flex w-full cursor-pointer select-none items-center gap-2 rounded-sm px-2 py-1.5 text-sm hover:bg-accent hover:text-accent-foreground",
      data:  { action: "click->ruby-ui--sheet#open click->ruby-ui--dropdown-menu#close" }
    ) do
      heroicon icon, variant: :outline, options: { class: "size-4" }
      plain label.call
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

  def website_href
    url = @event_supplier.website.to_s.strip
    url =~ %r{\A[a-z][a-z0-9+.-]*://}i ? url : "https://#{url}"
  end

  def detail_item(label, icon:, value_class: "text-base", wrapper_class: "", &block)
    div(class: "flex items-start gap-3 #{wrapper_class}") do
      div(class: "flex size-9 shrink-0 items-center justify-center rounded-md bg-muted text-muted-foreground") do
        heroicon icon, variant: :outline, options: { class: "size-5" }
      end
      div(class: "min-w-0") do
        p(class: "text-sm font-medium text-muted-foreground") { label }
        p(class: "#{value_class} mt-0.5 break-words") { yield }
      end
    end
  end
end
