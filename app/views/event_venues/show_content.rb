# frozen_string_literal: true

class Views::EventVenues::ShowContent < Views::Base
  def initialize(event_venue:)
    @event_venue = event_venue
  end

  def view_template
    div(id: "event-venue-show-content-#{@event_venue.id}") do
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

        if @event_venue.contracts.attached? || @event_venue.packages.attached?
          Card do
            CardHeader do
              CardTitle { "Attachments" }
            end
            CardContent do
              div(class: "grid divide-y md:grid-cols-2 md:divide-x md:divide-y-0") do
                if @event_venue.contracts.attached?
                  div(class: "pb-6 md:pb-0 md:pr-6") do
                    p(class: "text-base font-semibold mb-1") { "Contracts" }
                    div(class: "space-y-4") do
                      @event_venue.contracts.each do |contract|
                        render Views::Shared::AttachmentPreview.new(attachment: contract)
                      end
                    end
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

  def website_href
    url = @event_venue.website.to_s.strip
    url =~ %r{\A[a-z][a-z0-9+.-]*://}i ? url : "https://#{url}"
  end

  def venue_address
    return "" unless @event_venue.address
    [ @event_venue.address.lines.join(", "), @event_venue.address.city_state_country ].compact_blank.join(", ")
  end
end
