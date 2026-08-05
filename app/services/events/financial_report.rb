module Events
  class FinancialReport
    CANCELLED_STATUS = "cancelled"

    STATUSES = (EventVenue.statuses.keys & EventSupplier.statuses.keys)
                 .excluding(CANCELLED_STATUS)
                 .sort_by(&:to_s)
                 .freeze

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

    Snapshot = Data.define(:currency, :venues, :suppliers, :status_counts) do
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

    def initialize(event:, status: nil)
      @event  = event
      @status = status.to_s.presence_in(STATUSES)
    end

    def call
      Snapshot.new(
        currency:      @event.currency,
        venues:        Group.new(title: "Venues",    lines: venue_lines),
        suppliers:     Group.new(title: "Suppliers", lines: supplier_lines),
        status_counts: status_counts
      )
    end

    private

    def statuses
      @status ? [ @status ] : STATUSES
    end

    def venue_lines
      @event.event_venues
            .where(status: statuses)
            .includes(:remittances)
            .order(status: :desc, role: :asc)
            .map { |venue| build_line(venue, subtitle: venue.role.humanize) }
    end

    def supplier_lines
      @event.event_suppliers
            .where(status: statuses)
            .includes(:remittances, :supplier_category)
            .order(status: :desc, name: :asc)
            .map { |supplier| build_line(supplier, subtitle: supplier.supplier_category&.name) }
    end

    def status_counts
      tallies = Hash.new(0)
      [ @event.event_venues, @event.event_suppliers ].each do |scope|
        scope.where(status: STATUSES).group(:status).count.each { |status, count| tallies[status] += count }
      end
      STATUSES.index_with { |status| tallies[status] }.merge("all" => STATUSES.sum { |status| tallies[status] })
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
