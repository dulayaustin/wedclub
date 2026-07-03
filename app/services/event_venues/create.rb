module EventVenues
  class Create
    Result = Data.define(:success, :event_venue) do
      def success? = success
    end

    def initialize(event:, event_venue_params:)
      @event              = event
      @event_venue_params = event_venue_params
    end

    def call
      event_venue = @event.event_venues.new(@event_venue_params)

      if event_venue.save
        Result.new(success: true, event_venue: event_venue)
      else
        Result.new(success: false, event_venue: event_venue)
      end
    end
  end
end
