require "rails_helper"

RSpec.describe "Venues", type: :system do
  let(:user) { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user, owner: true) } }

  before do
    sign_in_as(user)
    select_account(account)
  end

  describe "GET /venues" do
    context "with no venues" do
      before { visit venues_path }

      it "loads the venues page" do
        expect(page).to have_css("h1", text: "Venues")
      end

      it "has an Add Venue button" do
        expect(page).to have_button("Add Venue")
      end

      it "shows the empty state message" do
        expect(page).to have_text("No venues yet. Add your first venue!")
      end
    end

    context "with existing venues" do
      let!(:venue) { create(:venue, name: "Seaside Garden", venue_type: :garden, address: build(:address, addressable: nil, city: "Miami", country: "USA")) }

      before { visit venues_path }

      it "displays the venue name" do
        expect(page).to have_css("td", text: "Seaside Garden")
      end

      it "displays the venue type badge" do
        expect(page).to have_css("td", text: "Garden")
      end

      it "displays the city and country" do
        expect(page).to have_css("td", text: "Miami")
        expect(page).to have_css("td", text: "USA")
      end

      it "has Edit and Delete actions" do
        expect(page).to have_button("Edit")
        expect(page).to have_button("Delete")
      end
    end
  end

  describe "GET /venues/:id" do
    let!(:venue) { create(:venue, name: "Crystal Ballroom", venue_type: :hall, address: build(:address, addressable: nil, city: "Chicago", country: "USA"), phone_number: "+1-312-555-0100", notes: "Parking available") }

    before { visit venue_path(venue) }

    it "loads the venue detail page" do
      expect(page).to have_css("h1", text: "Crystal Ballroom")
    end

    it "displays the venue type" do
      expect(page).to have_text("Hall")
    end

    it "displays the city and country" do
      expect(page).to have_text("Chicago")
      expect(page).to have_text("USA")
    end

    it "displays the phone number" do
      expect(page).to have_text("+1-312-555-0100")
    end

    it "displays notes" do
      expect(page).to have_text("Parking available")
    end

    it "has Back link" do
      expect(page).to have_link("Back")
    end
  end

  describe "adding a venue via the sheet", js: true do
    before { visit venues_path }

    it "opens the Add Venue sheet and creates a venue" do
      click_button "Add Venue"
      expect(page).to have_css("h3", text: "Add Venue")

      fill_in "venue_name", with: "The Rosewood Estate"
      find('input[name="venue[venue_type]"]', visible: :all).set("hotel")
      fill_in "venue_city", with: "Beverly Hills"
      fill_in "venue_country", with: "USA"
      within("form#venue-add-form") { click_button "Add Venue" }

      expect(page).to have_css("td", text: "The Rosewood Estate")
    end

    context "with missing name" do
      it "keeps the sheet open with an error" do
        click_button "Add Venue"
        find('input[name="venue[venue_type]"]', visible: :all).set("beach")
        within("form#venue-add-form") { find("input[type=submit], button[type=submit]").click }

        expect(page).to have_css("h3", text: "Add Venue")
      end
    end
  end

  describe "editing a venue via the sheet", js: true do
    let!(:venue) { create(:venue, name: "Old Barn", venue_type: :garden) }

    before { visit venues_path }

    it "opens the Edit Venue sheet and updates the venue" do
      within("#venue-row-#{venue.id}") { click_button "Edit" }
      expect(page).to have_css("h3", text: "Edit Venue")

      fill_in "venue_name", with: "New Barn"
      within("form#venue-edit-form-#{venue.id}") { click_button "Update Venue" }

      expect(page).to have_css("td", text: "New Barn")
      expect(page).not_to have_css("td", exact_text: "Old Barn")
    end

    context "with blank name" do
      it "keeps the sheet open with an error" do
        within("#venue-row-#{venue.id}") { click_button "Edit" }
        fill_in "venue_name", with: ""
        within("form#venue-edit-form-#{venue.id}") { find("input[type=submit], button[type=submit]").click }

        expect(page).to have_css("h3", text: "Edit Venue")
      end
    end
  end

  describe "deleting a venue", js: true do
    let!(:venue) { create(:venue, name: "The Teardown Terrace", venue_type: :beach) }

    it "deletes the venue row" do
      visit venues_path
      expect(page).to have_css("td", text: "The Teardown Terrace")

      within("#venue-row-#{venue.id}") { click_button "Delete" }
      find("[role='alertdialog'] button", text: "Delete").trigger("click")

      expect(page).not_to have_css("td", text: "The Teardown Terrace")
    end
  end
end
