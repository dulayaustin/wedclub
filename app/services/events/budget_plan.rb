module Events
  class BudgetPlan
    include PayableStatusFilter

    VENUE_SUBTITLE = "Venue"
    SUPPLIER_SUBTITLE = "Supplier category"
    UNCATEGORIZED_NAME = "Uncategorized"

    Line = Data.define(:budget_item, :name, :subtitle, :allocated, :actual, :paid) do
      def variance = allocated - actual
      def budgeted? = budget_item.present?
      def over_budget? = budgeted? && variance.negative?
    end

    Group = Data.define(:title, :lines) do
      def allocated = lines.sum(&:allocated)
      def actual    = lines.sum(&:actual)
      def paid      = lines.sum(&:paid)
      def variance  = allocated - actual
      def any?      = lines.any?
    end

    Snapshot = Data.define(:currency, :total_budget, :venues, :suppliers, :status_counts) do
      def groups    = [ venues, suppliers ]
      def allocated = groups.sum(&:allocated)
      def actual    = groups.sum(&:actual)
      def paid      = groups.sum(&:paid)
      def variance  = allocated - actual
      def any?      = groups.any?(&:any?)

      def unallocated = total_budget && total_budget - allocated
      def remaining   = total_budget && total_budget - actual

      def over_allocated? = unallocated&.negative? || false
      def over_budget?    = remaining&.negative? || false
    end

    def initialize(event:, status: nil)
      @event  = event
      @status = status.to_s.presence_in(STATUSES)
    end

    def call
      Snapshot.new(
        currency:      @event.currency,
        total_budget:  @event.total_budget,
        venues:        Group.new(title: "Venues",    lines: venue_lines),
        suppliers:     Group.new(title: "Suppliers", lines: supplier_lines),
        status_counts: status_counts
      )
    end

    private

    def venue_lines
      grouped = @event.event_venues
                      .where(status: statuses)
                      .includes(:remittances)
                      .group_by(&:role)

      budgeted = @event.budget_items.for_venues.map do |budget_item|
        build_line(budget_item, name: budget_item.name, subtitle: VENUE_SUBTITLE,
                   records: grouped.delete(budget_item.venue_role) || [])
      end

      unbudgeted = grouped.map do |role, event_venues|
        build_line(nil, name: "#{role.humanize} venue", subtitle: VENUE_SUBTITLE, records: event_venues)
      end

      budgeted + unbudgeted
    end

    def supplier_lines
      grouped = @event.event_suppliers
                      .where(status: statuses)
                      .includes(:remittances, :supplier_category)
                      .group_by(&:supplier_category_id)

      budgeted = @event.budget_items.for_suppliers.includes(:supplier_category).map do |budget_item|
        build_line(budget_item, name: budget_item.name, subtitle: SUPPLIER_SUBTITLE,
                   records: grouped.delete(budget_item.supplier_category_id) || [])
      end

      unbudgeted = grouped.map do |supplier_category_id, event_suppliers|
        build_line(nil, name: supplier_category_name(supplier_category_id, event_suppliers),
                   subtitle: SUPPLIER_SUBTITLE, records: event_suppliers)
      end

      budgeted + unbudgeted.sort_by { |line| line.name.to_s }
    end

    def supplier_category_name(supplier_category_id, event_suppliers)
      return UNCATEGORIZED_NAME if supplier_category_id.nil?

      event_suppliers.first.supplier_category.name
    end

    def build_line(budget_item, name:, subtitle:, records:)
      Line.new(
        budget_item: budget_item,
        name:        name,
        subtitle:    subtitle,
        allocated:   budget_item&.allocated_cost || 0,
        actual:      records.sum { |record| record.actual_cost || 0 },
        paid:        records.sum { |record| record.remittances.sum(&:amount) }
      )
    end
  end
end
