module Guests
  class GroupRsvpTallies
    Tally = Data.define(:attending, :declined, :no_reply) do
      def initialize(attending: 0, declined: 0, no_reply: 0) = super

      def seats = attending + declined + no_reply
    end

    def initialize(guests:)
      @guests = guests
    end

    def call
      tallies = seat_counts.transform_values { |counts| Tally.new(**counts.transform_keys(&:to_sym)) }
      tallies.default = Tally.new
      tallies
    end

    private

    def seat_counts
      guest_counts.each_with_object({}) do |((guest_group_id, rsvp_status, allow_plus_one, plus_one_rsvp_status), count), seats|
        group_seats = (seats[guest_group_id] ||= Hash.new(0))
        group_seats[rsvp_status] += count
        group_seats[plus_one_status(rsvp_status, plus_one_rsvp_status)] += count if allow_plus_one
      end
    end

    def guest_counts
      @guests
        .where.not(guest_group_id: nil)
        .left_joins(:plus_one)
        .group(:guest_group_id, :rsvp_status, :allow_plus_one, plus_ones[:rsvp_status])
        .count
    end

    def plus_ones = Guest.arel_table.alias("plus_ones_guests")

    def plus_one_status(rsvp_status, plus_one_rsvp_status)
      return plus_one_rsvp_status if plus_one_rsvp_status

      rsvp_status == "no_reply" ? "no_reply" : "declined"
    end
  end
end
