# frozen_string_literal: true

class Views::Events::ShowContent < Views::Base
  VENUE_ROLES = %w[ceremony reception].freeze

  def initialize(event:, overview:)
    @event    = event
    @overview = overview
  end

  def view_template
    div(id: "event-show-content-#{@event.id}") do
      render_header

      div(class: "grid grid-cols-1 lg:grid-cols-3 gap-6") do
        div(class: "lg:col-span-2") do
          render_details_card
        end

        div(class: "space-y-6") do
          render_venues_card
          render_suppliers_card
        end
      end
    end
  end

  private

  def render_header
    div(class: "mb-6 flex items-start justify-between gap-3") do
      div(class: "flex flex-wrap items-center gap-3") do
        Heading(level: 1) { @event.title }
        # Theme isn't badged here — the Event Details card right below carries it.
        Badge(variant: countdown_variant) { countdown_label } if @event.event_date.present?
      end

      if current_account_owner?
        Sheet do
          # Edit is the only action here, so a single responsive trigger beats a
          # mobile kebab menu — and rendering the form once keeps its field ids
          # (event_title, event_theme, …) unique in the DOM.
          SheetTrigger do
            # aria-label carries the name below the sm breakpoint, where the
            # visible label collapses and the button is icon-only.
            Button(class: "gap-1.5", aria: { label: "Edit" }) do
              heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
              span(class: "hidden sm:inline") { "Edit" }
            end
          end
          SheetContent(side: :right, class: "sm:max-w-lg") do
            SheetHeader do
              SheetTitle { "Edit Event" }
            end
            SheetMiddle do
              render Views::Events::Form.new(
                event:      @event,
                sheet_mode: true,
                form_id:    "event-edit-form-#{@event.id}"
              )
            end
          end
        end
      end
    end
  end

  def render_details_card
    Card do
      CardHeader do
        CardTitle { "Event Details" }
      end
      CardContent do
        # Single column on phones — two columns leaves too little width and
        # detail_item's break-words splits dates mid-word ("Decembe r 17").
        div(class: "grid grid-cols-1 sm:grid-cols-2 gap-x-4 gap-y-5") do
          detail_item("Date", icon: "calendar") do
            format_event_date(@event.event_date, zone: @event.time_zone, format: DatetimeFormatting::EVENT_DATE_LONG).presence || "—"
          end
          detail_item("Theme", icon: "sparkles") { @event.theme.presence || "—" }
          detail_item("Time Zone", icon: "globe-alt") { @event.time_zone.presence || "—" }
          detail_item("Currency", icon: "banknotes") { @event.currency.presence || "—" }
          detail_item("Guests", icon: "users") do
            a(href: guests_path, class: "hover:underline") { @overview.guest_count.to_s }
          end
        end
      end
    end
  end

  def render_venues_card
    Card do
      CardHeader do
        CardTitle { "Venues" }
      end
      CardContent(class: "space-y-4") do
        VENUE_ROLES.each do |role|
          venue = @overview.venues_by_role[role]

          div(class: "flex items-start justify-between gap-3") do
            div(class: "min-w-0") do
              p(class: "text-sm font-medium text-muted-foreground") { role.humanize }
              if venue
                a(href: event_venue_path(venue), class: "text-base hover:underline break-words") { venue.name }
              else
                a(href: event_venue_role_path(role), class: "text-base text-muted-foreground hover:underline") { "Not assigned" }
              end
            end
            if venue
              Badge(variant: status_badge_variant(venue.status), class: "shrink-0") { venue.status.humanize }
            end
          end
        end
      end
    end
  end

  def render_suppliers_card
    Card do
      CardHeader do
        CardTitle { "Suppliers" }
      end
      CardContent(class: "space-y-3") do
        if @overview.supplier_total.zero?
          Text(class: "text-sm text-muted-foreground") { "No suppliers yet." }
        else
          div(class: "flex flex-wrap items-center gap-2") do
            EventSupplier.statuses.keys.each do |status|
              count = @overview.supplier_counts[status].to_i
              next if count.zero?
              Badge(variant: status_badge_variant(status)) { "#{count} #{status.humanize.downcase}" }
            end
          end
          Text(class: "text-sm text-muted-foreground") do
            plain "#{@overview.supplier_total} #{'supplier'.pluralize(@overview.supplier_total)} total"
          end
        end

        Link(href: event_suppliers_path, variant: :ghost, size: :sm, class: "px-0") { "View all suppliers →" }
      end
    end
  end

  def status_badge_variant(status)
    case status
    when "prospective" then :sky
    when "booked"      then :success
    when "cancelled"   then :destructive
    else :outline
    end
  end

  # Time.zone is already the event's zone here (ApplicationController wraps every
  # request in around_action :use_event_time_zone).
  def days_until_event
    @days_until_event ||= (@event.event_date.in_time_zone(@event.time_zone).to_date - Time.zone.today).to_i
  end

  def countdown_label
    case days_until_event
    when 0     then "Today"
    when 1     then "Tomorrow"
    when 1..   then "In #{days_until_event} days"
    else            "#{days_until_event.abs} #{'day'.pluralize(days_until_event.abs)} ago"
    end
  end

  def countdown_variant
    if days_until_event.negative?
      :outline
    elsif days_until_event.zero?
      :success
    else
      # Not :secondary — that token renders near-white on the card background.
      :sky
    end
  end
end
