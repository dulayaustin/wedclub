require "rails_helper"

RSpec.describe RsvpPages::CloseOnEventDayJob do
  include ActiveSupport::Testing::TimeHelpers

  let(:manila) { create(:account, time_zone: "Asia/Manila") }
  let(:los_angeles) { create(:account, time_zone: "America/Los_Angeles") }

  def rsvp_page_for(account, event_date)
    create(:event, account: account, event_date: event_date).create_rsvp_page!(enabled: true, closes_on: nil)
  end

  it "switches off pages whose event day has come in their own zone" do
    held_today, held_earlier, tomorrow, today_in_los_angeles_tomorrow, without_date =
      travel_to(Time.utc(2027, 1, 1)) do
        [
          rsvp_page_for(manila, Time.find_zone("Asia/Manila").local(2027, 2, 20, 16)),
          rsvp_page_for(manila, Time.find_zone("Asia/Manila").local(2027, 2, 10, 16)),
          rsvp_page_for(manila, Time.find_zone("Asia/Manila").local(2027, 2, 21, 9)),
          rsvp_page_for(los_angeles, Time.find_zone("America/Los_Angeles").local(2027, 2, 20, 16)),
          rsvp_page_for(manila, nil)
        ]
      end

    travel_to(Time.find_zone("Asia/Manila").local(2027, 2, 20, 0, 5)) { described_class.perform_now }

    expect([ held_today, held_earlier ].map(&:reload)).to all(have_attributes(enabled: false))
    expect([ tomorrow, today_in_los_angeles_tomorrow, without_date ].map(&:reload)).to all(have_attributes(enabled: true))
  end
end
