require "rails_helper"

RSpec.describe "EventVenues", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user)        { create(:user) }
  let!(:account)    { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)      { create(:event, account: account) }
  let!(:event_venue) { create(:event_venue, event: event, name: "Grand Ballroom", role: :ceremony, actual_cost: 20_000) }

  before do
    sign_in user
    # Sets both account and event session (AccountSessionsController picks account.events.first)
    post account_session_path, params: { account_id: account.id }
  end

  describe "GET /event_venues/:id — attachment previews" do
    it "renders inline previews via the shared AttachmentPreview component" do
      event_venue.contracts.attach(
        io: StringIO.new("fake-bytes"), filename: "contract.png", content_type: "image/png"
      )
      event_venue.packages.attach(
        io: StringIO.new("fake-bytes"), filename: "packages.pdf", content_type: "application/pdf"
      )

      get event_venue_path(event_venue)

      expect(response).to have_http_status(:success)
      expect(response.body).to match(/<img[^>]+contract\.png/)
      expect(response.body).to match(/<iframe[^>]+data-pdf-preview-target="viewer"/)
      expect(response.body).to include("Open packages.pdf")
      expect(response.body).to include("Download packages.pdf")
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

    context "attempting to change the role" do
      it "keeps the original role" do
        patch event_venue_path(event_venue),
              params: { event_venue: { name: "Beachfront Resort", role: "reception" } }

        expect(event_venue.reload.role).to eq("ceremony")
        expect(event_venue.name).to eq("Beachfront Resort")
      end
    end
  end

  describe "GET /event_venues — sorting" do
    let!(:reception) do
      create(:event_venue, event: event, name: "Aurora Gardens", role: :reception,
                           status: :booked, booked_at: 2.days.ago, actual_cost: 90_000,
                           start_at: 1.day.from_now, end_at: 2.days.from_now,
                           created_at: 1.day.ago)
    end

    before do
      event_venue.update!(name: "Zenith Chapel", status: :prospective,
                          start_at: nil, end_at: nil, created_at: 3.days.ago)
    end

    def expect_order(*names)
      positions = names.map { |name| response.body.index(name) }
      expect(positions).to all(be_present)
      expect(positions).to eq(positions.sort)
    end

    it "defaults to newest first" do
      get event_venues_path
      expect_order("Aurora Gardens", "Zenith Chapel")
    end

    it "sorts by venue name ascending" do
      get event_venues_path(sort: "name", direction: "asc")
      expect_order("Aurora Gardens", "Zenith Chapel")
    end

    it "sorts by venue name descending" do
      get event_venues_path(sort: "name", direction: "desc")
      expect_order("Zenith Chapel", "Aurora Gardens")
    end

    it "sorts by role" do
      get event_venues_path(sort: "role", direction: "asc")
      expect_order("Zenith Chapel", "Aurora Gardens")

      get event_venues_path(sort: "role", direction: "desc")
      expect_order("Aurora Gardens", "Zenith Chapel")
    end

    it "sorts by status in lifecycle order" do
      get event_venues_path(sort: "status", direction: "asc")
      expect_order("Zenith Chapel", "Aurora Gardens")
    end

    it "keeps venues without a start time last in both directions" do
      get event_venues_path(sort: "start_at", direction: "asc")
      expect_order("Aurora Gardens", "Zenith Chapel")

      get event_venues_path(sort: "start_at", direction: "desc")
      expect_order("Aurora Gardens", "Zenith Chapel")
    end

    it "keeps venues without an end time last in both directions" do
      get event_venues_path(sort: "end_at", direction: "asc")
      expect_order("Aurora Gardens", "Zenith Chapel")

      get event_venues_path(sort: "end_at", direction: "desc")
      expect_order("Aurora Gardens", "Zenith Chapel")
    end

    it "sorts by cost descending" do
      get event_venues_path(sort: "cost", direction: "desc")
      expect_order("Aurora Gardens", "Zenith Chapel")
    end

    it "marks only the active column with aria-sort and offers the opposite direction" do
      get event_venues_path(sort: "name", direction: "asc")

      expect(response.body.scan('aria-sort="ascending"').size).to eq(1)
      expect(response.body.scan('aria-sort="none"').size).to eq(5)
      expect(response.body).to include(%(href="#{event_venues_path(sort: "name", direction: "desc")}"))
      expect(response.body).to include(%(href="#{event_venues_path(sort: "cost", direction: "asc")}"))
    end

    it "ignores an unpermitted sort column and falls back to newest first" do
      get event_venues_path(sort: "notes; DROP TABLE event_venues", direction: "asc")

      expect(response).to have_http_status(:success)
      expect_order("Aurora Gardens", "Zenith Chapel")
    end

    it "falls back to the default direction when the direction is unpermitted" do
      get event_venues_path(sort: "name", direction: "asc; DROP TABLE event_venues")

      expect(response).to have_http_status(:success)
      expect_order("Zenith Chapel", "Aurora Gardens")
    end

    it "remembers the chosen sort on a later visit without params" do
      get event_venues_path(sort: "name", direction: "desc")
      get event_venues_path

      expect_order("Zenith Chapel", "Aurora Gardens")
      expect(response.body).to include('aria-sort="descending"')
    end

    it "persists the sort on the user and survives a new session" do
      get event_venues_path(sort: "name", direction: "desc")

      expect(user.reload.sort_preference("event_venues"))
        .to eq({ "column" => "name", "direction" => "desc" })

      reset!
      sign_in user
      post account_session_path, params: { account_id: account.id }
      get event_venues_path

      expect_order("Zenith Chapel", "Aurora Gardens")
    end

    it "does not leak one user's sort preference to another" do
      get event_venues_path(sort: "name", direction: "desc")

      other_user = create(:user)
      account.account_users.create!(user: other_user)
      reset!
      sign_in other_user
      post account_session_path, params: { account_id: account.id }
      get event_venues_path

      expect_order("Aurora Gardens", "Zenith Chapel")
      expect(other_user.reload.sort_preferences).to eq({})
    end

    it "clears the saved preference when the reset link is followed" do
      get event_venues_path(sort: "name", direction: "asc")
      expect(user.reload.sort_preferences).to be_present

      get event_venues_path(sort: "none")

      expect(user.reload.sort_preferences).to eq({})
      expect_order("Aurora Gardens", "Zenith Chapel")
      expect(response.body.scan('aria-sort="none"').size).to eq(6)
    end

    it "offers the reset link once the active column is descending" do
      get event_venues_path(sort: "name", direction: "desc")

      expect(response.body).to include(%(href="#{event_venues_path(sort: "none")}"))
    end

    it "does not let a speculative prefetch overwrite the saved sort" do
      get event_venues_path(sort: "name", direction: "asc")

      get event_venues_path(sort: "name", direction: "desc"),
          headers: { "X-Sec-Purpose" => "prefetch" }

      expect(response).to have_http_status(:success)
      expect(user.reload.sort_preference("event_venues"))
        .to eq({ "column" => "name", "direction" => "asc" })
    end

    it "does not let a speculative prefetch clear the saved sort" do
      get event_venues_path(sort: "name", direction: "asc")

      get event_venues_path(sort: "none"), headers: { "X-Sec-Purpose" => "prefetch" }

      expect(user.reload.sort_preference("event_venues"))
        .to eq({ "column" => "name", "direction" => "asc" })
    end

    it "opts the sort headings out of turbo prefetching" do
      get event_venues_path

      sort_heading_links = Nokogiri::HTML(response.body).css("th[aria-sort] a")

      expect(sort_heading_links.size).to eq(6)
      expect(sort_heading_links.map { |link| link["data-turbo-prefetch"] }).to all(eq("false"))
    end

    it "does not save a preference for a visit with no sort params" do
      get event_venues_path

      expect(user.reload.sort_preferences).to eq({})
    end
  end
end
