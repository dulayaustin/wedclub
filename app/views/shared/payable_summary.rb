# frozen_string_literal: true

class Views::Shared::PayableSummary < Views::Base
  def initialize(payable:)
    @payable = payable
  end

  def view_template
    div(class: "space-y-2") do
      p(class: "text-base font-semibold") { @payable.name }
      div(class: "flex flex-wrap gap-x-6 gap-y-1") do
        summary_item("Actual Cost") do
          format_currency(@payable.actual_cost, currency: @payable.currency).presence || "—"
        end
        if @payable.booked_at.present?
          summary_item("Booked At") { format_event_date(@payable.booked_at, zone: @payable.time_zone) }
        end
      end
    end
  end

  private

  def summary_item(label)
    div do
      p(class: "text-xs font-medium text-muted-foreground") { label }
      p(class: "text-sm") { yield }
    end
  end
end
