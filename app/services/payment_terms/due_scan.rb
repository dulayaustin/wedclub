module PaymentTerms
  # Finds the payment terms of an account that have hit a reminder milestone.
  #
  # PaymentTerm#due_date can fall back to #computed_due_date (anchor + offset),
  # so terms can't be filtered in SQL — they're loaded and classified in Ruby.
  class DueScan
    LEAD_DAYS = 7

    Hit = Data.define(:payment_term, :kind, :due_date)

    Result = Data.define(:success, :hits) do
      def success? = success
    end

    def initialize(account:, today: nil)
      @account = account
      @today   = today
    end

    def call
      Result.new(success: true, hits: payment_terms.filter_map { |term| classify(term) })
    end

    private

    def today
      @today ||= @account.in_zone { Time.zone.today }
    end

    def payment_terms
      payables.flat_map { |payable| payable.payment_terms.includes(:remittances).to_a }
    end

    def payables
      events = @account.events
      venues    = EventVenue.where(event: events).where.not(status: :cancelled)
      suppliers = EventSupplier.where(event: events).where.not(status: :cancelled)
      venues.to_a + suppliers.to_a
    end

    def classify(term)
      due = to_local_date(term.due_date)
      return nil if due.blank?
      return nil if term.payment_status == :paid

      kind = kind_for(due)
      return nil if kind.nil?

      Hit.new(payment_term: term, kind: kind, due_date: due)
    end

    # #computed_due_date can hand back a Time. A due date is calendar-local, so
    # collapse to a Date in the account's zone before comparing to avoid drifting
    # a day across the UTC boundary.
    def to_local_date(value)
      return nil if value.blank?
      return value if value.is_a?(Date) && !value.is_a?(DateTime)

      value.in_time_zone(@account.time_zone).to_date
    end

    def kind_for(due)
      if due < today
        :payment_overdue
      elsif due == today
        :payment_due_today
      elsif due <= today + LEAD_DAYS
        :payment_due_soon
      end
    end
  end
end
