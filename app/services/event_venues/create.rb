module EventVenues
  class Create
    Result = Data.define(:success, :event_venue, :venue) do
      def success? = success
    end

    def initialize(event:, event_venue_params:, venue_params:, new_venue_mode:)
      @event              = event
      @event_venue_params = event_venue_params
      @venue_params       = venue_params
      @new_venue_mode     = new_venue_mode
    end

    def call
      event_venue = @event.event_venues.new(@event_venue_params)
      venue       = nil

      if @new_venue_mode && event_venue.venue_id.blank?
        venue = Venue.new(@venue_params)
        unless venue.save
          return Result.new(success: false, event_venue: event_venue, venue: venue)
        end
        event_venue.venue_id = venue.id
      end

      if event_venue.save
        Result.new(success: true, event_venue: event_venue, venue: venue)
      else
        Result.new(success: false, event_venue: event_venue, venue: venue)
      end
    end
  end
end
