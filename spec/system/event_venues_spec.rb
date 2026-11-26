require "rails_helper"

RSpec.describe "EventVenues", type: :system do
  let(:user) { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event) { create(:event, account: account) }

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
      let!(:event_venue) { create(:event_venue, event: event, name: "Grand Ballroom", role: :ceremony) }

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
        create(:event_venue, :booked, event: event, name: "Grand Ballroom", role: :ceremony)
      end

      before { visit event_venue_path(event_venue) }

      it "renders the show page with status badge and Booked At timestamp" do
        expect(page).to have_css("h1", text: "Grand Ballroom")
        expect(page).to have_text("Booked")
        expect(page).to have_text("Booked At")
      end
    end

    context "with both roles taken" do
      let!(:ceremony_venue) { create(:event_venue, event: event, name: "Grand Ballroom", role: :ceremony) }
      let!(:reception_venue) { create(:event_venue, event: event, name: "Garden Chapel", role: :reception) }

      before { visit event_venues_path }

      it "does not show the Assign Venue button" do
        expect(page).not_to have_button("Assign Venue")
      end
    end

    context "when removing a venue assignment", js: true do
      let!(:event_venue) { create(:event_venue, event: event, name: "Grand Ballroom", role: :ceremony) }

      before { visit event_venues_path }

      it "removes the venue row" do
        within("#event-venue-row-#{event_venue.id}") { click_button "Delete" }
        find("[role='alertdialog'] button", text: "Delete").trigger("click")

        expect(page).not_to have_css("td", text: "Grand Ballroom")
        expect(page).to have_text("No venues assigned yet.")
      end
    end
  end

  describe "booking and cancelling from the show page", js: true do
    context "when prospective" do
      let!(:event_venue) { create(:event_venue, event: event, name: "Grand Ballroom", role: :ceremony, actual_cost: 20_000) }

      before { visit event_venue_path(event_venue) }

      it "shows a Book button that marks the venue booked" do
        click_button "Book"

        expect(page).to have_css("#event-venue-header-#{event_venue.id}", text: "Booked")
        expect(event_venue.reload.status).to eq("booked")
        expect(event_venue.booked_at).not_to be_nil
      end
    end

    context "when prospective without an actual cost" do
      let!(:event_venue) { create(:event_venue, event: event, name: "Grand Ballroom", role: :ceremony, actual_cost: nil) }

      before { visit event_venue_path(event_venue) }

      it "disables the Book button" do
        expect(page).to have_button("Book", disabled: true)
      end
    end

    context "when booked" do
      let!(:event_venue) { create(:event_venue, :booked, event: event, name: "Grand Ballroom", role: :ceremony) }

      before { visit event_venue_path(event_venue) }

      it "offers Cancel Booking in the actions menu and cancels after confirmation" do
        click_button "Actions"
        click_button "Cancel Booking"
        find("[role='alertdialog'] button", text: "Cancel booking").trigger("click")

        expect(page).to have_css("#event-venue-header-#{event_venue.id}", text: "Cancelled")
        expect(event_venue.reload.status).to eq("cancelled")
        expect(event_venue.cancelled_at).not_to be_nil
      end

      it "surfaces Contract & Payment Terms as a header button" do
        within("#event-venue-header-#{event_venue.id}") do
          click_button "Contract & Payment Terms"
        end

        expect(page).to have_css("h3", text: "Contract & Payment Terms")
      end
    end

    context "when deleting from the actions menu" do
      let!(:event_venue) { create(:event_venue, event: event, name: "Grand Ballroom", role: :ceremony) }

      before { visit event_venue_path(event_venue) }

      it "removes the assignment and returns to the index" do
        click_button "Actions"
        click_button "Delete"
        find("[role='alertdialog'] button", text: "Delete").trigger("click")

        expect(page).to have_current_path(event_venues_path)
        expect(EventVenue.exists?(event_venue.id)).to be(false)
      end
    end
  end

  describe "assigning a venue via the sheet", js: true do
    let!(:existing_venue) { create(:event_venue, event: event, name: "Aurora Chapel", role: :reception) }

    before { visit event_venues_path }

    it "opens the Assign Venue sheet and creates a venue assignment" do
      click_button "Assign Venue"
      expect(page).to have_css("h3", text: "Assign Venue")

      within("form#event-venue-add-form") do
        fill_in "event_venue_name", with: "Grand Ballroom"
        find("input#event_venue_venue_type", visible: false).set("hall")
        find("input#event_venue_role", visible: false).set("ceremony")
        click_button "Assign Venue"
      end

      expect(page).to have_css("h1", text: "Grand Ballroom")
      expect(page).to have_current_path(event_venue_path(EventVenue.order(:created_at).last))
    end
  end

  describe "assigning a venue from its role page", js: true do
    before { visit event_venue_role_path(role: "ceremony") }

    it "shows the role as read-only and opens the new venue's show page" do
      click_button "Add Ceremony details"
      expect(page).to have_css("h3", text: "Assign Ceremony Venue")

      within("form#event-venue-add-form") do
        expect(page).to have_no_css("button", text: "Select a role")
        expect(page).to have_field("event_venue_role_display", with: "Ceremony", disabled: true)
        fill_in "event_venue_name", with: "Grand Ballroom"
        find("input#event_venue_venue_type", visible: false).set("hall")
        click_button "Assign Venue"
      end

      expect(page).to have_css("h1", text: "Grand Ballroom")
      expect(page).to have_current_path(event_venue_path(EventVenue.find_by!(role: :ceremony)))
    end
  end

  describe "navigating from the row", js: true do
    let!(:event_venue) { create(:event_venue, event: event, name: "Grand Ballroom", role: :ceremony, actual_cost: 20_000) }

    before { visit event_venues_path }

    it "opens the show page when a non-interactive part of the row is clicked" do
      find("#event-venue-row-#{event_venue.id} td", text: "Ceremony").click

      expect(page).to have_css("h1", text: "Grand Ballroom")
      expect(page).to have_current_path(event_venue_path(event_venue))
    end

    it "stays on the index when an action inside the row is clicked" do
      within("#event-venue-row-#{event_venue.id}") { click_button "Edit" }

      expect(page).to have_css("h3", text: "Edit Venue Assignment")
      expect(page).to have_current_path(event_venues_path)
    end
  end

  describe "editing a venue assignment via the sheet", js: true do
    let!(:event_venue) { create(:event_venue, event: event, name: "Grand Ballroom", role: :ceremony, actual_cost: 20_000) }

    before { visit event_venues_path }

    it "opens the Edit sheet and updates the venue assignment" do
      within("#event-venue-row-#{event_venue.id}") { click_button "Edit" }
      expect(page).to have_css("h3", text: "Edit Venue Assignment")

      within("form#event-venue-edit-form-#{event_venue.id}") do
        expect(page).to have_field("event_venue_role_display", with: "Ceremony", disabled: true)
        expect(page).to have_no_css("button", text: "Select a role")
        fill_in "event_venue_name", with: "Beachfront Resort"
        click_button "Update Assignment"
      end

      expect(page).to have_css("td", text: "Beachfront Resort")
      expect(page).not_to have_css("td", exact_text: "Grand Ballroom")
    end
  end

  describe "contract upload limit", js: true do
    let!(:event_venue) { create(:event_venue, :booked, event: event, name: "Grand Ballroom", role: :ceremony) }
    let(:form_id) { Views::Shared::ContractForm.dom_id(event_venue) }
    let(:limit_hint) { "Limit reached — remove a file to upload another." }

    before do
      4.times do |index|
        event_venue.contracts.attach(io: StringIO.new("bytes"), filename: "existing-#{index}.png", content_type: "image/png")
      end

      visit event_venue_path(event_venue)
      click_button "Contract & Payment Terms"
      expect(page).to have_css("h3", text: "Contract & Payment Terms")
    end

    it "disables the upload input once the fifth file lands and re-enables it after a removal" do
      expect(page).to have_no_text(limit_hint)

      within("form##{form_id}") do
        attach_file("event_venue_contracts", browser_readable_fixture("receipt.png"))
      end

      expect(page).to have_text(limit_hint)
      expect(page).to have_css("form##{form_id} input#event_venue_contracts[disabled]", visible: :all)
      expect(event_venue.reload.contracts.count).to eq(5)

      within("form##{form_id}") { first("button[aria-label='Remove file']").click }
      click_button "Remove"

      expect(page).to have_no_text(limit_hint)
      expect(page).to have_css("form##{form_id} input#event_venue_contracts:not([disabled])", visible: :all)
      expect(event_venue.reload.contracts.count).to eq(4)
    end
  end

  describe "uploading attachments", js: true do
    let!(:event_venue) { create(:event_venue, :booked, event: event, name: "Grand Ballroom", role: :ceremony) }

    before { visit event_venue_path(event_venue) }

    it "saves a contract as soon as it is chosen and keeps earlier uploads" do
      form_id = Views::Shared::ContractForm.dom_id(event_venue)
      click_button "Contract & Payment Terms"

      within("form##{form_id}") do
        expect(page).to have_no_button("Save")
        attach_file("event_venue_contracts", browser_readable_fixture("receipt.png"))
        expect(page).to have_css("li", count: 1)
        attach_file("event_venue_contracts", browser_readable_fixture("receipt.png"))
        expect(page).to have_css("li", count: 2)
      end

      expect(event_venue.reload.contracts.count).to eq(2)
    end

    it "saves a package as soon as it is chosen and keeps earlier uploads" do
      form_id = Views::Shared::PackagesForm.dom_id(event_venue)
      click_button "Actions"
      click_button "Packages"

      within("form##{form_id}") do
        expect(page).to have_no_button("Save")
        attach_file("event_venue_packages", browser_readable_fixture("receipt.png"))
        expect(page).to have_css("li", count: 1)
        attach_file("event_venue_packages", browser_readable_fixture("receipt.png"))
        expect(page).to have_css("li", count: 2)
      end

      expect(event_venue.reload.packages.count).to eq(2)
    end
  end

  describe "sorting the venues table" do
    let!(:ceremony) do
      create(:event_venue, event: event, name: "Aurora Chapel", role: :ceremony,
                           actual_cost: 20_000, created_at: 2.days.ago)
    end
    let!(:reception) do
      create(:event_venue, event: event, name: "Zenith Ballroom", role: :reception,
                           actual_cost: 90_000, created_at: 1.day.ago)
    end

    before { visit event_venues_path }

    def first_venue_name
      page.first("tbody tr").text
    end

    def sort_by(label)
      within("thead") { click_link label }
    end

    it "lists the newest venue first by default" do
      expect(first_venue_name).to include("Zenith Ballroom")
      expect(page).to have_css('th[aria-sort="none"]', count: 6)
    end

    it "sorts ascending on the first click of a heading" do
      sort_by "Venue"

      expect(first_venue_name).to include("Aurora Chapel")
      expect(page).to have_css('th[aria-sort="ascending"]', text: "Venue")
    end

    it "toggles to descending on a second click" do
      sort_by "Venue"
      sort_by "Venue"

      expect(first_venue_name).to include("Zenith Ballroom")
      expect(page).to have_css('th[aria-sort="descending"]', text: "Venue")
    end

    it "clears the sort on the third click of the same heading" do
      sort_by "Venue"
      sort_by "Venue"
      sort_by "Venue"

      expect(page).to have_css('th[aria-sort="none"]', count: 6)
      expect(first_venue_name).to include("Zenith Ballroom")
      expect(user.reload.sort_preferences).to eq({})
    end

    it "moves the active heading when another column is clicked" do
      sort_by "Venue"
      sort_by "Cost"

      expect(page).to have_css('th[aria-sort="none"]', text: "Venue")
      expect(page).to have_css('th[aria-sort="ascending"]', text: "Cost")
      expect(page).to have_css('th[aria-sort="ascending"]', count: 1)
    end

    it "keeps the chosen sort when returning to the index" do
      sort_by "Venue"
      expect(first_venue_name).to include("Aurora Chapel")

      visit event_venue_path(reception)
      visit event_venues_path

      expect(first_venue_name).to include("Aurora Chapel")
      expect(page).to have_css('th[aria-sort="ascending"]', text: "Venue")
    end
  end
end
