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
          unless @event_supplier.status_cancelled?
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
                    supplier_categories: @event_supplier.event.supplier_categories.order(:name),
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
                Button(variant: :outline) { "Contract & Payment Terms" }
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
          Link(href: event_suppliers_path, variant: :ghost) { "Back" }
        end
      end

      div(class: "space-y-6") do
        div(class: "grid grid-cols-2 gap-4") do
          detail_item("Category") { @event_supplier.supplier_category&.name || "—" }
          detail_item("Website", value_class: "text-sm mt-0.5") do
            if @event_supplier.website.present?
              a(href: website_href, target: "_blank", rel: "noopener", class: "underline hover:text-foreground") { @event_supplier.website }
            else
              "—"
            end
          end
          detail_item("Actual Cost") do
            format_currency(@event_supplier.actual_cost, currency: @event_supplier.currency).presence || "—"
          end
          if @event_supplier.status_booked?
            detail_item("Booked At") { format_event_date(@event_supplier.booked_at, zone: @event_supplier.time_zone) }
          end
          if @event_supplier.status_cancelled?
            detail_item("Cancelled At") { format_event_date(@event_supplier.cancelled_at, zone: @event_supplier.time_zone) }
          end
          detail_item("Notes", value_class: "text-sm mt-0.5 whitespace-pre-line") { @event_supplier.notes.presence || "—" }
        end

        if @event_supplier.contract.attached?
          render Views::Shared::AttachmentPreview.new(attachment: @event_supplier.contract, label: "Contract")
        end

        if @event_supplier.packages.attached?
          div do
            p(class: "text-sm font-medium text-muted-foreground mb-1") { "Packages" }
            div(class: "space-y-4") do
              @event_supplier.packages.each do |pkg|
                render Views::Shared::AttachmentPreview.new(attachment: pkg)
              end
            end
          end
        end

        render Views::Shared::ContactsList.new(contactable: @event_supplier)

        unless @event_supplier.status_prospective?
          render Views::Shared::PaymentsSection.new(
            payable:    @event_supplier,
            manageable: @event_supplier.status_booked?
          )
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

  def website_href
    url = @event_supplier.website.to_s.strip
    url =~ %r{\A[a-z][a-z0-9+.-]*://}i ? url : "https://#{url}"
  end

  def detail_item(label, value_class: "text-sm mt-0.5", &block)
    div do
      p(class: "text-sm font-medium text-muted-foreground") { label }
      p(class: value_class) { yield }
    end
  end
end
