module Events
  class FinancialReport
    STATUSES = %w[booked prospective].freeze

    Line = Data.define(
      :payable,
      :name,
      :subtitle,
      :status,
      :actual_cost,
      :paid,
      :unpaid,
      :payments
    ) do
      def overpaid? = unpaid.negative?
    end

    Group = Data.define(:title, :lines) do
      def actual_cost = lines.sum(&:actual_cost)
      def paid        = lines.sum(&:paid)
      def unpaid      = lines.sum(&:unpaid)
      def any?        = lines.any?
    end

    Snapshot = Data.define(:currency, :venues, :suppliers) do
      def groups      = [ venues, suppliers ]
      def actual_cost = groups.sum(&:actual_cost)
      def paid        = groups.sum(&:paid)
      def unpaid      = groups.sum(&:unpaid)
      def any?        = groups.any?(&:any?)

      def paid_percentage
        return 0 unless actual_cost.positive?
        (paid / actual_cost * 100).clamp(0, 100)
      end

      def payment_status
        return :unpaid   if paid.zero?
        return :overpaid if unpaid.negative?
        return :paid     if actual_cost.positive? && paid >= actual_cost
        :partial
      end
    end

    def initialize(event:)
      @event = event
    end

    def call
      Snapshot.new(
        currency:  @event.currency,
        venues:    Group.new(title: "Venues",    lines: venue_lines),
        suppliers: Group.new(title: "Suppliers", lines: supplier_lines)
      )
    end

    private

    def venue_lines
      @event.event_venues
            .where(status: STATUSES)
            .includes(:remittances)
            .order(status: :desc, role: :asc)
            .map { |venue| build_line(venue, subtitle: venue.role.humanize) }
    end

    def supplier_lines
      @event.event_suppliers
            .where(status: STATUSES)
            .includes(:remittances, :supplier_category)
            .order(status: :desc, name: :asc)
            .map { |supplier| build_line(supplier, subtitle: supplier.supplier_category&.name) }
    end

    def build_line(payable, subtitle:)
      payments = payable.remittances.sort_by { |remittance| [ remittance.paid_at, remittance.id ] }
      cost     = payable.actual_cost || 0
      paid     = payments.sum(&:amount)

      Line.new(
        payable:     payable,
        name:        payable.name,
        subtitle:    subtitle,
        status:      payable.status,
        actual_cost: cost,
        paid:        paid,
        unpaid:      cost - paid,
        payments:    payments
      )
    end
  end
end
