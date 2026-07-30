module Events
  # Read-only aggregate snapshot backing the event Overview page.
  #
  # Unlike the write services there is no failure branch for a controller to
  # act on, so this returns a plain Snapshot rather than the Result(success:)
  # pattern used by EventSuppliers::Create and friends.
  class Overview
    Snapshot = Data.define(
      :guest_count,
      :venues_by_role,
      :supplier_counts,
      :supplier_total
    )

    def initialize(event:)
      @event = event
    end

    def call
      Snapshot.new(
        guest_count:     @event.guests.count,
        venues_by_role:  @event.event_venues.index_by(&:role),
        supplier_counts: supplier_counts,
        supplier_total:  suppliers.size
      )
    end

    private

    def suppliers
      @suppliers ||= @event.event_suppliers.to_a
    end

    def supplier_counts
      suppliers.group_by(&:status).transform_values(&:size)
    end
  end
end
