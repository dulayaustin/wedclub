require "rails_helper"

RSpec.describe "EventVenues", type: :system do
  let(:user) { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event) { create(:event, account: account) }
  let!(:venue) { create(:venue, name: "Grand Ballroom") }

  before do
    sign_in_as(user)
    select_account(account)
  end

  describe "GET /event_venues" do
    context "with no venues assigned" do
      before { visit event_venues_path }

      it "shows the empty state message" do
        expect(page).to have_text("No venues assigned yet.")
      end

      it "shows the Assign Venue button" do
        expect(page).to have_button("Assign Venue")
      end
    end

    context "with venues assigned" do
      let!(:event_venue) { create(:event_venue, event: event, venue: venue, role: :ceremony) }

      before { visit event_venues_path }

      it "loads the venues page" do
        expect(page).to have_css("h1", text: "Venues")
      end

      it "displays the assigned venue" do
        expect(page).to have_css("td", text: "Grand Ballroom")
        expect(page).to have_css("td", text: "Ceremony")
      end

      it "displays the status badge" do
        expect(page).to have_css("td", text: "Prospective")
      end
    end

    context "viewing the show page for a booked venue" do
      let!(:event_venue) do
        create(:event_venue, :booked, event: event, venue: venue, role: :ceremony)
      end

      before { visit event_venue_path(event_venue) }

      it "renders the show page with status badge and Booked At timestamp" do
        expect(page).to have_css("h1", text: "Grand Ballroom")
        expect(page).to have_text("Booked")
        expect(page).to have_text("Booked At")
      end
    end

    context "with both roles taken" do
      let!(:venue2) { create(:venue, name: "Garden Chapel") }
      let!(:ceremony_venue) { create(:event_venue, event: event, venue: venue, role: :ceremony) }
      let!(:reception_venue) { create(:event_venue, event: event, venue: venue2, role: :reception) }

      before { visit event_venues_path }

      it "does not show the Assign Venue button" do
        expect(page).not_to have_button("Assign Venue")
      end
    end

    context "when removing a venue assignment", js: true do
      let!(:event_venue) { create(:event_venue, event: event, venue: venue, role: :ceremony) }

      before { visit event_venues_path }

      it "removes the venue row" do
        within("#event-venue-row-#{event_venue.id}") { click_button "Delete" }
        find("[role='alertdialog'] button", text: "Delete").trigger("click")

        expect(page).not_to have_css("td", text: "Grand Ballroom")
        expect(page).to have_text("No venues assigned yet.")
      end
    end
  end

  describe "booking and cancelling from the row", js: true do
    context "when prospective" do
      let!(:event_venue) { create(:event_venue, event: event, venue: venue, role: :ceremony) }

      before { visit event_venues_path }

      it "shows a Book button that marks the venue booked" do
        within("#event-venue-row-#{event_venue.id}") { click_button "Book" }

        within("#event-venue-row-#{event_venue.id}") do
          expect(page).to have_css("td", text: "Booked")
        end
        expect(event_venue.reload.status).to eq("booked")
        expect(event_venue.booked_at).not_to be_nil
      end
    end

    context "when booked" do
      let!(:event_venue) { create(:event_venue, :booked, event: event, venue: venue, role: :ceremony) }

      before { visit event_venues_path }

      it "shows a Cancel button that marks the venue cancelled after confirmation" do
        within("#event-venue-row-#{event_venue.id}") { click_button "Cancel" }
        find("[role='alertdialog'] button", text: "Cancel booking").trigger("click")

        within("#event-venue-row-#{event_venue.id}") do
          expect(page).to have_css("td", text: "Cancelled")
        end
        expect(event_venue.reload.status).to eq("cancelled")
        expect(event_venue.cancelled_at).not_to be_nil
      end
    end
  end

  describe "assigning a venue via the sheet", js: true do
    before { visit event_venues_path }

    it "opens the Assign Venue sheet and creates a venue assignment" do
      click_button "Assign Venue"
      expect(page).to have_css("h3", text: "Assign Venue")

      within("form#event-venue-add-form") do
        click_button "Select a venue"
        find("[data-ruby-ui--combobox-target='item']", text: "Grand Ballroom").click
        find("input#event_venue_role", visible: false).set("ceremony")
        click_button "Assign Venue"
      end

      expect(page).to have_css("td", text: "Grand Ballroom")
      expect(page).to have_css("td", text: "Ceremony")
    end
  end

  describe "editing a venue assignment via the sheet", js: true do
    let!(:venue2) { create(:venue, name: "Beachfront Resort") }
    let!(:event_venue) { create(:event_venue, event: event, venue: venue, role: :ceremony) }

    before { visit event_venues_path }

    it "opens the Edit sheet and updates the venue assignment" do
      within("#event-venue-row-#{event_venue.id}") { click_button "Edit" }
      expect(page).to have_css("h3", text: "Edit Venue Assignment")

      within("form#event-venue-edit-form-#{event_venue.id}") do
        click_button venue.name
        find("[data-ruby-ui--combobox-target='item']", text: "Beachfront Resort").click
        click_button "Update Assignment"
      end

      expect(page).to have_css("td", text: "Beachfront Resort")
      expect(page).not_to have_css("td", exact_text: "Grand Ballroom")
    end
  end
end
