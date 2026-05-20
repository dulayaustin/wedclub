# frozen_string_literal: true

class Views::EventVenues::ShowContent < Views::Base
  def initialize(event_venue:)
    @event_venue = event_venue
  end

  def view_template
    div(id: "event-venue-show-content-#{@event_venue.id}") do
      div(class: "flex items-center justify-between mb-6") do
        div(class: "flex items-center gap-3") do
          Heading(level: 1) { @event_venue.venue.name }
          Badge(variant: :outline) { @event_venue.role.humanize }
          Badge(variant: status_badge_variant) { @event_venue.status.humanize }
        end
        div(class: "flex items-center gap-2") do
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
                  venues:          Venue.order(:name),
                  available_roles: available_roles_for_edit,
                  sheet_mode:      true,
                  form_id:         "event-venue-edit-form-#{@event_venue.id}"
                )
              end
            end
          end
          Link(href: event_venues_path, variant: :ghost) { "Back" }
        end
      end

      div(class: "space-y-6") do
        div(class: "grid grid-cols-2 gap-4") do
          detail_item("Start") { @event_venue.start_at&.strftime("%b %-d, %Y %-l:%M %p") || "—" }
          detail_item("End")   { @event_venue.end_at&.strftime("%b %-d, %Y %-l:%M %p") || "—" }
          detail_item("Actual Cost") do
            @event_venue.actual_cost ? "$#{'%.2f' % @event_venue.actual_cost}" : "—"
          end
          detail_item("Notes") { @event_venue.notes.presence || "—" }
          if @event_venue.status_booked?
            detail_item("Booked At") { @event_venue.booked_at&.strftime("%b %-d, %Y %-l:%M %p") }
          end
          if @event_venue.status_cancelled?
            detail_item("Cancelled At") { @event_venue.cancelled_at&.strftime("%b %-d, %Y %-l:%M %p") }
          end
        end

        if @event_venue.contract.attached?
          div do
            p(class: "text-sm font-medium text-muted-foreground mb-1") { "Contract" }
            a(
              href:   rails_blob_path(@event_venue.contract, disposition: :attachment),
              target: "_blank",
              class:  "text-sm underline hover:text-foreground"
            ) { @event_venue.contract.filename.to_s }
          end
        end

        if @event_venue.packages.attached?
          div do
            p(class: "text-sm font-medium text-muted-foreground mb-1") { "Packages" }
            div(class: "space-y-1") do
              @event_venue.packages.each do |pkg|
                div do
                  a(
                    href:   rails_blob_path(pkg, disposition: :attachment),
                    target: "_blank",
                    class:  "text-sm underline hover:text-foreground"
                  ) { pkg.filename.to_s }
                end
              end
            end
          end
        end

        terms = @event_venue.payment_terms.to_a
        if terms.any?
          div do
            p(class: "text-sm font-medium text-muted-foreground mb-2") { "Payment Terms" }
            Table do
              TableHeader do
                TableRow do
                  TableHead { "Description" }
                  TableHead { "Amount" }
                  TableHead { "Due" }
                end
              end
              TableBody do
                terms.each do |term|
                  TableRow do
                    TableCell { term.description.presence || "—" }
                    TableCell { format_amount(term) }
                    TableCell { term.due_date&.strftime("%b %-d, %Y") || "—" }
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

  def format_amount(term)
    abs = term.absolute_amount
    formatted_abs = abs ? "$#{'%.2f' % abs}" : "—"
    if term.amount_type_percentage?
      "#{formatted_abs} (#{term.amount_value}%)"
    else
      formatted_abs
    end
  end

  def status_badge_variant
    case @event_venue.status
    when "prospective" then :outline
    when "booked"      then :default
    when "cancelled"   then :destructive
    else :outline
    end
  end

  def available_roles_for_edit
    taken = @event_venue.event.event_venues.where.not(id: @event_venue.id).pluck(:role)
    EventVenue.roles.keys.reject { |r| taken.include?(r) }
  end

  def detail_item(label, &block)
    div do
      p(class: "text-sm font-medium text-muted-foreground") { label }
      p(class: "text-sm mt-0.5") { yield }
    end
  end
end
