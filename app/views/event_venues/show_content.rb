# frozen_string_literal: true

class Views::EventVenues::ShowContent < Views::Base
  def self.dom_id(event_venue) = "event-venue-show-content-#{event_venue.id}"

  def initialize(event_venue:)
    @event_venue = event_venue
  end

  def view_template
    div(id: self.class.dom_id(@event_venue)) do
      div(class: "space-y-6") do
        div(class: "grid grid-cols-1 lg:grid-cols-3 gap-6") do
          div(class: "lg:col-span-2") do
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
                  unless limited_access?
                    detail_item("Actual Cost", icon: "banknotes") do
                      format_currency(@event_venue.actual_cost, currency: @event_venue.currency).presence || "—"
                    end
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
          end

          div(class: "space-y-6") do
            render Views::Shared::ContactsList.new(contactable: @event_venue)
          end

          unless @event_venue.status_prospective? || limited_access?
            div(class: "lg:col-span-2") do
              render Views::Shared::PaymentsSection.new(
                payable:    @event_venue,
                manageable: @event_venue.status_booked?
              )
            end
          end
        end

        if contracts.any? || packages.any?
          Card do
            CardHeader do
              CardTitle { "Attachments" }
            end
            CardContent do
              div(class: "grid divide-y md:grid-cols-2 md:divide-x md:divide-y-0") do
                if contracts.any?
                  div(class: "min-w-0 pb-6 md:pb-0 md:pr-6") do
                    p(class: "text-base font-semibold mb-1") { "Contract" }
                    div(class: "space-y-4") do
                      contracts.each do |contract|
                        render Views::Shared::AttachmentPreview.new(attachment: contract)
                      end
                    end
                  end
                end

                if packages.any?
                  div(class: "min-w-0 pt-6 md:pt-0 md:pl-6") do
                    p(class: "text-base font-semibold mb-1") { "Packages" }
                    div(class: "space-y-4") do
                      packages.each do |package|
                        render Views::Shared::AttachmentPreview.new(attachment: package)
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

  def contracts
    return [] if limited_access?

    @contracts ||= persisted_attachments(@event_venue, :contracts)
  end

  def packages
    return [] if limited_access?

    @packages ||= persisted_attachments(@event_venue, :packages)
  end

  def website_href
    url = @event_venue.website.to_s.strip
    url =~ %r{\A[a-z][a-z0-9+.-]*://}i ? url : "https://#{url}"
  end

  def venue_address
    return "" unless @event_venue.address
    [ @event_venue.address.lines.join(", "), @event_venue.address.city_state_country ].compact_blank.join(", ")
  end
end
