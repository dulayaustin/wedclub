module Guests
  class RsvpSearch
    MINIMUM_QUERY_LENGTH = 3
    MAXIMUM_RESULTS = 5

    Result = Data.define(:query, :guests, :more, :shared_names) do
      def searched? = query.length >= MINIMUM_QUERY_LENGTH

      def more? = more

      def group_name_for(guest)
        guest.guest_group&.name if shared_names.include?(RsvpSearch.comparable_name(guest))
      end
    end

    def self.comparable_name(guest) = guest.full_name.squish.downcase

    def initialize(event:, query:)
      @event = event
      @query = query.to_s.squish
    end

    def call
      Result.new(
        query: @query,
        guests: matches.first(MAXIMUM_RESULTS),
        more: matches.size > MAXIMUM_RESULTS,
        shared_names: shared_names
      )
    end

    private

    def shared_names
      matches.map { |guest| self.class.comparable_name(guest) }.tally.select { |_name, count| count > 1 }.keys
    end

    def matches
      return [] if @query.length < MINIMUM_QUERY_LENGTH

      @matches ||= @event.invited_guests.search_by_name_words(@query).includes(:guest_group).order(:first_name, :last_name, :id).limit(MAXIMUM_RESULTS + 1).to_a
    end
  end
end
