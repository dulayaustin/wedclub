# frozen_string_literal: true

class Views::Events::ShowContent < Views::Base
  VENUE_ROLES = %w[ceremony reception].freeze

  def self.dom_id(event) = "event-show-content-#{event.id}"

  def initialize(event:, overview:)
    @event    = event
    @overview = overview
  end

  def view_template
    div(id: self.class.dom_id(@event)) do
      div(class: "grid grid-cols-1 lg:grid-cols-3 gap-6") do
        div(class: "lg:col-span-2 space-y-6") do
          render_details_card
          render_upcoming_payments_card unless limited_access?
        end

        div(class: "space-y-6") do
          render_venues_card
          render_suppliers_card
        end
      end
    end
  end

  private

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
          detail_item("Guests", icon: "users", value_tag: :div) { render_guest_counts }
          detail_item("Time Zone", icon: "globe-alt") { @event.time_zone.presence || "—" }
          detail_item("Currency", icon: "banknotes") { @event.currency.presence || "—" }
        end

        Separator(class: "my-5")

        div(class: "space-y-5") do
          detail_item("Theme", icon: "sparkles", value_class: "text-base whitespace-pre-line") do
            @event.theme_description.presence || "—"
          end
          detail_item("Color Palette", icon: "swatch", value_tag: :div) { render_theme_colors }
          detail_item("Hashtag", icon: "hashtag") { @event.hashtag.presence || "—" }
        end
      end
    end
  end

  def render_guest_counts
    div(class: "flex items-baseline gap-1 tabular-nums") do
      guest_count_link(@overview.attending_guest_count, tooltip: "Attending", href: guests_path(rsvp: "attending"), color_class: "text-success")
      span(class: "text-muted-foreground") { "/" }
      guest_count_link(@overview.guest_count, tooltip: "Invited", href: guests_path, color_class: "text-foreground")
    end
  end

  def guest_count_link(count, tooltip:, href:, color_class:)
    Tooltip do
      TooltipTrigger do
        a(href: href, class: [ "hover:underline", color_class ], aria: { label: "#{count} #{tooltip.downcase}" }) { count.to_s }
      end
      TooltipContent(class: "peer-focus-within:visible peer-focus-within:animate-in peer-focus-within:fade-in-0") { tooltip }
    end
  end

  def render_theme_colors
    theme_colors = @event.theme_color_list
    return plain("—") if theme_colors.empty?

    div(class: "mt-1 flex flex-wrap gap-2") do
      theme_colors.each { |theme_color| theme_color_chip(theme_color) }
    end
  end

  def theme_color_chip(theme_color)
    Tooltip do
      TooltipTrigger(
        tabindex: 0,
        class:    "inline-flex items-center gap-2 rounded-full border border-border py-1 pl-1 pr-3 text-sm " \
                  "focus-visible:outline-none focus-visible:ring-1 focus-visible:ring-ring",
        aria:     { label: "#{theme_color.name}, #{theme_color.hex}" }
      ) do
        span(class: "size-5 rounded-full ring-1 ring-border", style: "background-color: #{theme_color.swatch_hex}")
        span { theme_color.name }
      end
      TooltipContent(class: "font-mono") { theme_color.hex }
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

  def render_upcoming_payments_card
    Card do
      CardHeader do
        CardTitle { "Upcoming Payments" }
      end
      CardContent do
        if @overview.upcoming_payments.empty?
          Text(class: "text-sm text-muted-foreground") { "No upcoming payments." }
        else
          render_upcoming_payments_table
        end
      end
    end
  end

  def render_upcoming_payments_table
    Table do
      TableHeader do
        TableRow do
          TableHead { "Supplier" }
          TableHead { "Due Date" }
          TableHead(class: "text-right") { "Amount" }
        end
      end
      TableBody do
        @overview.upcoming_payment_months.each do |payment_month|
          payment_month.payments.each { |payment| render_upcoming_payment_row(payment) }
          render_upcoming_payment_month_total(payment_month)
        end
      end
    end
  end

  def render_upcoming_payment_row(payment)
    TableRow(
      class: "cursor-pointer",
      data:  {
        controller:         "row-link",
        action:             "click->row-link#navigate",
        row_link_url_value: payable_path(payment.payable)
      }
    ) do
      TableCell do
        a(href: payable_path(payment.payable), class: "font-medium hover:underline break-words") { payment.payable.name }
        if payment.payment_term.description.present?
          p(class: "text-sm text-muted-foreground") { payment.payment_term.description }
        end
      end
      TableCell do
        div(class: "flex flex-wrap items-center gap-2") do
          span { format_event_date(payment.due_date, zone: @event.time_zone) }
          Badge(variant: :destructive) { "Overdue" } if payment.overdue?
        end
      end
      TableCell(class: "text-right whitespace-nowrap") do
        format_currency(payment.amount, currency: @event.currency).presence || "—"
      end
    end
  end

  def render_upcoming_payment_month_total(payment_month)
    TableRow(id: "upcoming-payments-total-#{payment_month.month.strftime('%Y-%m')}", class: "bg-muted/60 hover:bg-muted/60") do
      TableCell(class: "text-right text-sm font-semibold", colspan: 2) { "#{payment_month.month.strftime('%B %Y')} total" }
      TableCell(class: "text-right whitespace-nowrap text-base font-semibold tabular-nums") do
        format_currency(payment_month.total, currency: @event.currency)
      end
    end
  end

  def payable_path(payable)
    case payable
    when EventSupplier then event_supplier_path(payable)
    when EventVenue    then event_venue_path(payable)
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
end
