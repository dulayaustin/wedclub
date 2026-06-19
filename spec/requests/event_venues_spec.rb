require "rails_helper"

RSpec.describe "EventVenues", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user)        { create(:user) }
  let!(:account)    { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)      { create(:event, account: account) }
  let!(:venue)      { create(:venue, name: "Grand Ballroom") }
  let!(:event_venue) { create(:event_venue, event: event, venue: venue, role: :ceremony) }

  before do
    sign_in user
    # Sets both account and event session (AccountSessionsController picks account.events.first)
    post account_session_path, params: { account_id: account.id }
  end

  describe "GET /event_venues/:id — attachment previews" do
    it "renders inline previews via the shared AttachmentPreview component" do
      event_venue.contract.attach(
        io: StringIO.new("fake-bytes"), filename: "contract.png", content_type: "image/png"
      )
      event_venue.packages.attach(
        io: StringIO.new("fake-bytes"), filename: "packages.pdf", content_type: "application/pdf"
      )

      get event_venue_path(event_venue)

      expect(response).to have_http_status(:success)
      expect(response.body).to match(/<img[^>]+contract\.png/)
      expect(response.body).to match(/<embed[^>]+type="application\/pdf"/)
      expect(response.body).to include("Open / Download packages.pdf")
    end
  end

  describe "PATCH /event_venues/:id" do
    context "Book — status change to booked" do
      it "sets booked_at via model callback" do
        patch event_venue_path(event_venue),
              params: { event_venue: { status: "booked" } }

        expect(event_venue.reload.status).to eq("booked")
        expect(event_venue.booked_at).not_to be_nil
      end
    end

    context "Cancel — status change to cancelled" do
      before { event_venue.update!(status: :booked) }

      it "sets cancelled_at via model callback" do
        patch event_venue_path(event_venue),
              params: { event_venue: { status: "cancelled" } }

        expect(event_venue.reload.status).to eq("cancelled")
        expect(event_venue.cancelled_at).not_to be_nil
      end
    end

    context "editing booked_at on an already-booked venue" do
      before { event_venue.update!(status: :booked) }

      it "updates booked_at without changing status" do
        chosen = 10.days.ago.change(usec: 0)
        patch event_venue_path(event_venue),
              params: { event_venue: { booked_at: chosen.iso8601 } }

        expect(event_venue.reload.booked_at).to be_within(1.second).of(chosen)
        expect(event_venue.status).to eq("booked")
      end
    end
  end
end
