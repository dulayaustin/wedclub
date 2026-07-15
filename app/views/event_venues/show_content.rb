# frozen_string_literal: true

class Views::EventVenues::ShowContent < Views::Base
  def initialize(event_venue:)
    @event_venue = event_venue
  end

  def view_template
    div(id: "event-venue-show-content-#{@event_venue.id}") do
      div(class: "mb-6 flex items-start justify-between gap-3") do
        div(class: "flex flex-wrap items-center gap-3") do
          Heading(level: 1) { @event_venue.name }
          Badge(variant: :outline) { @event_venue.role.humanize }
          Badge(variant: :outline) { @event_venue.venue_type.humanize } if @event_venue.venue_type
          Badge(variant: status_badge_variant) { @event_venue.status.humanize }
        end

        unless @event_venue.status_cancelled?
          div(class: "flex items-center gap-2") do
            div(class: "hidden sm:flex items-center gap-2") do
              edit_sheet(form_id: "event-venue-edit-form-#{@event_venue.id}-desktop") do
                SheetTrigger do
                  Button(class: "gap-1.5") do
                    heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
                    plain "Edit"
                  end
                end
              end

              if @event_venue.status_booked?
                contract_sheet(form_id: "event-venue-contract-form-#{@event_venue.id}-desktop") do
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
                  edit_sheet(form_id: "event-venue-edit-form-#{@event_venue.id}-mobile") do
                    menu_sheet_trigger("pencil-square") { "Edit" }
                  end

                  if @event_venue.status_booked?
                    contract_sheet(form_id: "event-venue-contract-form-#{@event_venue.id}-mobile") do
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
                CardTitle { "Venue Details" }
              end
              CardContent do
                div(class: "grid grid-cols-2 gap-x-4 gap-y-5") do
                  detail_item("Address", icon: "map-pin") { venue_address.presence || "—" }
                  detail_item("Website", icon: "globe-alt") do
                    if @event_venue.website.present?
                      a(href: website_href, target: "_blank", rel: "noopener", class: "underline hover:text-foreground") { @event_venue.website }
                    else
                      "—"
                    end
                  end
                  detail_item("Start", icon: "calendar") { format_event_datetime(@event_venue.start_at, zone: @event_venue.time_zone).presence || "—" }
                  detail_item("End", icon: "calendar-days") { format_event_datetime(@event_venue.end_at, zone: @event_venue.time_zone).presence || "—" }
                  detail_item("Actual Cost", icon: "banknotes") do
                    format_currency(@event_venue.actual_cost, currency: @event_venue.currency).presence || "—"
                  end
                  if @event_venue.status_booked?
                    detail_item("Booked At", icon: "check-circle") { format_event_date(@event_venue.booked_at, zone: @event_venue.time_zone) }
                  end
                  if @event_venue.status_cancelled?
                    detail_item("Cancelled At", icon: "x-circle") { format_event_date(@event_venue.cancelled_at, zone: @event_venue.time_zone) }
                  end
                  detail_item("Notes", icon: "document-text", wrapper_class: "col-span-2", value_class: "text-base whitespace-pre-line") { @event_venue.notes.presence || "—" }
                end
              end
            end

            unless @event_venue.status_prospective?
              render Views::Shared::PaymentsSection.new(
                payable:    @event_venue,
                manageable: @event_venue.status_booked?
              )
            end
          end

          div(class: "space-y-6") do
            render Views::Shared::ContactsList.new(contactable: @event_venue)
          end
        end

        if @event_venue.contract.attached? || @event_venue.packages.attached?
          Card do
            CardHeader do
              CardTitle { "Attachments" }
            end
            CardContent do
              div(class: "grid divide-y md:grid-cols-2 md:divide-x md:divide-y-0") do
                if @event_venue.contract.attached?
                  div(class: "pb-6 md:pb-0 md:pr-6") do
                    render Views::Shared::AttachmentPreview.new(attachment: @event_venue.contract, label: "Contract")
                  end
                end

                if @event_venue.packages.attached?
                  div(class: "pt-6 md:pt-0 md:pl-6") do
                    p(class: "text-base font-semibold mb-1") { "Packages" }
                    div(class: "space-y-4") do
                      @event_venue.packages.each do |pkg|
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
          SheetTitle { "Edit Venue Assignment" }
        end
        SheetMiddle do
          render Views::EventVenues::Form.new(
            event_venue:     @event_venue,
            available_roles: available_roles_for_edit,
            sheet_mode:      true,
            form_id:         form_id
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
            payable:      @event_venue,
            parent_param: "event_venue",
            form_url:     event_venue_contract_path(@event_venue),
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
    case @event_venue.status
    when "prospective" then :sky
    when "booked"      then :success
    when "cancelled"   then :destructive
    else :outline
    end
  end

  def available_roles_for_edit
    taken = @event_venue.event.event_venues.where.not(id: @event_venue.id).pluck(:role)
    EventVenue.roles.keys.reject { |r| taken.include?(r) }
  end

  def website_href
    url = @event_venue.website.to_s.strip
    url =~ %r{\A[a-z][a-z0-9+.-]*://}i ? url : "https://#{url}"
  end

  def venue_address
    return "" unless @event_venue.address
    [ @event_venue.address.lines.join(", "), @event_venue.address.city_state_country ].compact_blank.join(", ")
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
