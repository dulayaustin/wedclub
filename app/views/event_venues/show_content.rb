# frozen_string_literal: true

class Views::EventVenues::ShowContent < Views::Base
  def initialize(event_venue:)
    @event_venue = event_venue
  end

  def view_template
    div(id: "event-venue-show-content-#{@event_venue.id}") do
      div(class: "flex items-center justify-between mb-6") do
        div(class: "flex items-center gap-3") do
          Heading(level: 1) { @event_venue.name }
          Badge(variant: :outline) { @event_venue.role.humanize }
          Badge(variant: status_badge_variant) { @event_venue.status.humanize }
        end
        div(class: "flex items-center gap-2") do
          unless @event_venue.status_cancelled?
            Sheet do
              SheetTrigger do
                Button(variant: :outline) { "Edit" }
              end
              SheetContent(side: :right, class: "sm:max-w-lg") do
                SheetHeader do
                  SheetTitle { "Edit Venue Assignment" }
                end
                SheetMiddle do
                  render Views::EventVenues::Form.new(
                    event_venue:     @event_venue,
                    available_roles: available_roles_for_edit,
                    sheet_mode:      true,
                    form_id:         "event-venue-edit-form-#{@event_venue.id}"
                  )
                end
              end
            end
          end
          if @event_venue.status_booked?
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
                    payable:      @event_venue,
                    parent_param: "event_venue",
                    form_url:     event_venue_contract_path(@event_venue),
                    form_id:      "event-venue-contract-form-#{@event_venue.id}"
                  )
                end
              end
            end
          end
          Link(href: event_venues_path, variant: :ghost) { "Back" }
        end
      end

      div(class: "space-y-6") do
        div(class: "grid grid-cols-2 gap-4") do
          detail_item("Type") { @event_venue.venue_type&.humanize || "—" }
          detail_item("Address", value_class: "text-sm mt-0.5") { venue_address.presence || "—" }
          detail_item("Website", value_class: "text-sm mt-0.5") do
            if @event_venue.website.present?
              a(href: website_href, target: "_blank", rel: "noopener", class: "underline hover:text-foreground") { @event_venue.website }
            else
              "—"
            end
          end
          detail_item("Start") { format_event_datetime(@event_venue.start_at, zone: @event_venue.time_zone).presence || "—" }
          detail_item("End")   { format_event_datetime(@event_venue.end_at, zone: @event_venue.time_zone).presence || "—" }
          detail_item("Actual Cost") do
            format_currency(@event_venue.actual_cost, currency: @event_venue.currency).presence || "—"
          end
          detail_item("Notes", value_class: "text-sm mt-0.5 whitespace-pre-line") { @event_venue.notes.presence || "—" }
          if @event_venue.status_booked?
            detail_item("Booked At") { format_event_date(@event_venue.booked_at, zone: @event_venue.time_zone) }
          end
          if @event_venue.status_cancelled?
            detail_item("Cancelled At") { format_event_datetime(@event_venue.cancelled_at, zone: @event_venue.time_zone) }
          end
        end

        if @event_venue.contract.attached?
          render Views::Shared::AttachmentPreview.new(attachment: @event_venue.contract, label: "Contract")
        end

        if @event_venue.packages.attached?
          div do
            p(class: "text-sm font-medium text-muted-foreground mb-1") { "Packages" }
            div(class: "space-y-4") do
              @event_venue.packages.each do |pkg|
                render Views::Shared::AttachmentPreview.new(attachment: pkg)
              end
            end
          end
        end

        render Views::Shared::ContactsList.new(contactable: @event_venue)

        unless @event_venue.status_prospective?
          render Views::Shared::PaymentsSection.new(
            payable:    @event_venue,
            manageable: @event_venue.status_booked?
          )
        end
      end
    end
  end

  private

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

  # Bare domains (e.g. "www.wedclub.ph") are stored as-is; prepend a scheme so
  # the link is absolute rather than resolving relative to the current path.
  def website_href
    url = @event_venue.website.to_s.strip
    url =~ %r{\A[a-z][a-z0-9+.-]*://}i ? url : "https://#{url}"
  end

  def venue_address
    return "" unless @event_venue.address
    [ @event_venue.address.lines.join(", "), @event_venue.address.city_state_country ].compact_blank.join(", ")
  end

  def detail_item(label, value_class: "text-sm mt-0.5", &block)
    div do
      p(class: "text-sm font-medium text-muted-foreground") { label }
      p(class: value_class) { yield }
    end
  end
end
