module RsvpPages
  class CloseExpiredJob < ApplicationJob
    queue_as :default

    def perform
      RsvpPage.closing_by(Date.current.next_day).includes(event: :account).find_each do |rsvp_page|
        rsvp_page.update!(enabled: false) if rsvp_page.closed?
      end
    end
  end
end
