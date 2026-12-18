module RsvpPages
  class CloseOnEventDayJob < ApplicationJob
    queue_as :default

    def perform
      RsvpPage.with_event_by(1.day.from_now).includes(event: :account).find_each do |rsvp_page|
        rsvp_page.update!(enabled: false) if rsvp_page.event_day_reached?
      end
    end
  end
end
