module Guests
  class RsvpSearch
    MINIMUM_QUERY_LENGTH = 3
    MAXIMUM_RESULTS = 5

    Result = Data.define(:query, :guests, :more) do
      def searched? = query.length >= MINIMUM_QUERY_LENGTH

      def more? = more
    end

    def initialize(event:, query:)
      @event = event
      @query = query.to_s.squish
    end

    def call
      Result.new(query: @query, guests: matches.first(MAXIMUM_RESULTS), more: matches.size > MAXIMUM_RESULTS)
    end

    private

    def matches
      return [] if @query.length < MINIMUM_QUERY_LENGTH

      @matches ||= @event.guests.search_by_name_words(@query).order(:first_name, :last_name, :id).limit(MAXIMUM_RESULTS + 1).to_a
    end
  end
end
