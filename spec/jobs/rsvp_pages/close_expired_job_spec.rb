require "rails_helper"

RSpec.describe RsvpPages::CloseExpiredJob do
  include ActiveSupport::Testing::TimeHelpers

  let(:manila) { create(:account, time_zone: "Asia/Manila") }
  let(:los_angeles) { create(:account, time_zone: "America/Los_Angeles") }

  def rsvp_page_for(account, closes_on)
    create(:event, account: account, event_date: Time.utc(2027, 6, 1)).create_rsvp_page!(enabled: true, closes_on: closes_on)
  end

  it "switches off pages whose closing day has ended in their own zone" do
    closed_in_manila, still_open_in_los_angeles, open_until_later, without_closing_date =
      travel_to(Time.find_zone("Asia/Manila").local(2027, 1, 10)) do
        [
          rsvp_page_for(manila, Date.new(2027, 1, 20)),
          rsvp_page_for(los_angeles, Date.new(2027, 1, 20)),
          rsvp_page_for(manila, Date.new(2027, 1, 21)),
          rsvp_page_for(manila, nil)
        ]
      end

    travel_to(Time.find_zone("Asia/Manila").local(2027, 1, 21, 1, 0)) do
      described_class.perform_now

      expect(closed_in_manila.reload).not_to be_enabled
      expect([ still_open_in_los_angeles, open_until_later, without_closing_date ].map(&:reload)).to all(be_enabled)
    end
  end
end
