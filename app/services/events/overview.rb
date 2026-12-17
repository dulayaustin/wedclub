module Events
  # Read-only aggregate snapshot backing the event Overview page.
  #
  # Unlike the write services there is no failure branch for a controller to
  # act on, so this returns a plain Snapshot rather than the Result(success:)
  # pattern used by EventSuppliers::Create and friends.
  class Overview
    Snapshot = Data.define(
      :guest_count,
      :attending_guest_count,
      :venues_by_role,
      :supplier_counts,
      :supplier_total,
      :upcoming_payments,
      :upcoming_payment_months
    )

    UpcomingPaymentMonth = Data.define(:month, :payments, :total)

    UpcomingPayment = Data.define(:payment_term, :payable, :due_date, :amount, :overdue) do
      def overdue? = overdue
    end

    def initialize(event:, include_cancelled: true)
      @event             = event
      @include_cancelled = include_cancelled
    end

    def call
      Snapshot.new(
        guest_count:             guest_counts_by_rsvp_status.values.sum,
        attending_guest_count:   guest_counts_by_rsvp_status.fetch("attending", 0),
        venues_by_role:          listed_venues.index_by(&:role),
        supplier_counts:         supplier_counts,
        supplier_total:          suppliers.size,
        upcoming_payments:       upcoming_payments,
        upcoming_payment_months: upcoming_payment_months
      )
    end

    private

    def guest_counts_by_rsvp_status
      @guest_counts_by_rsvp_status ||= @event.invited_guests.group(:rsvp_status).count
    end

    def suppliers
      @suppliers ||= (@include_cancelled ? @event.event_suppliers : @event.event_suppliers.not_status_cancelled).to_a
    end

    def listed_venues
      @include_cancelled ? @event.event_venues : @event.event_venues.not_status_cancelled
    end

    def supplier_counts
      suppliers.group_by(&:status).transform_values(&:size)
    end

    def upcoming_payments
      @upcoming_payments ||= active_payables
        .flat_map { |payable| payable.payment_terms.filter_map { |payment_term| build_upcoming_payment(payable, payment_term) } }
        .sort_by { |payment| [ payment.due_date, payment.payment_term.position, payment.payment_term.id ] }
    end

    def upcoming_payment_months
      upcoming_payments
        .group_by { |payment| payment.due_date.beginning_of_month }
        .map do |month, payments|
          UpcomingPaymentMonth.new(
            month:    month,
            payments: payments,
            total:    payments.sum { |payment| payment.amount.to_d }
          )
        end
    end

    def active_payables
      venues    = @event.event_venues.where.not(status: :cancelled).includes(payment_terms: :remittances)
      suppliers = @event.event_suppliers.where.not(status: :cancelled).includes(payment_terms: :remittances)
      venues.to_a + suppliers.to_a
    end

    def build_upcoming_payment(payable, payment_term)
      due_date = local_date(payment_term.due_date)
      return nil if due_date.blank? || due_date > upcoming_payments_horizon

      total = payment_term.absolute_amount
      paid  = payment_term.remittances.sum(&:amount)
      return nil if total.present? && total.positive? && paid >= total

      UpcomingPayment.new(
        payment_term: payment_term,
        payable:      payable,
        due_date:     due_date,
        amount:       total.present? ? total - paid : nil,
        overdue:      due_date < today
      )
    end

    def local_date(value)
      return nil if value.blank?
      return value if value.is_a?(Date) && !value.is_a?(DateTime)

      value.in_time_zone(@event.time_zone).to_date
    end

    def today
      @today ||= @event.in_zone { Time.zone.today }
    end

    def upcoming_payments_horizon
      @upcoming_payments_horizon ||= today.next_month.end_of_month
    end
  end
end
