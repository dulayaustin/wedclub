# frozen_string_literal: true

class Views::EventVenues::Show < Views::Base
  def initialize(event_venue:)
    @event_venue = event_venue
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new do
      render Views::EventVenues::ShowContent.new(event_venue: @event_venue)
    end
  end
end
