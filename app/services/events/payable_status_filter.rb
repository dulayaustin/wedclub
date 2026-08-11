module Events
  module PayableStatusFilter
    extend ActiveSupport::Concern

    ALL_STATUSES = "all"
    DEFAULT_STATUS = "booked"
    CANCELLED_STATUS = "cancelled"

    STATUSES = (EventVenue.statuses.keys & EventSupplier.statuses.keys)
                 .excluding(CANCELLED_STATUS)
                 .sort_by(&:to_s)
                 .freeze

    STATUS_FILTERS = [ ALL_STATUSES, *STATUSES ].freeze

    private

    def statuses
      @status ? [ @status ] : STATUSES
    end

    def status_counts
      tallies = Hash.new(0)
      [ @event.event_venues, @event.event_suppliers ].each do |scope|
        scope.where(status: STATUSES).group(:status).count.each { |status, count| tallies[status] += count }
      end
      STATUSES.index_with { |status| tallies[status] }.merge(ALL_STATUSES => STATUSES.sum { |status| tallies[status] })
    end
  end
end
