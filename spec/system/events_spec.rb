require "rails_helper"

RSpec.describe "Events", type: :system do
  let(:user) { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user, owner: true) } }
  let!(:event) do
    create(:event, account: account, title: "Smith & Jones Wedding",
           event_date: Date.new(2026, 6, 15), theme: "Black Tie")
  end

  before do
    sign_in_as(user)
    select_account(account) # with 1 event, redirects to event show and sets event session
  end

  describe "GET /events" do
    before { visit events_path }

    it "loads the events page" do
      expect(page).to have_css("h1", text: "Events")
    end

    it "displays the event title" do
      expect(page).to have_css("td", text: "Smith & Jones Wedding")
    end

    it "has a Select link for the event" do
      expect(page).to have_link("Select", href: event_path(event))
    end

    it "has an Edit button for the event" do
      expect(page).to have_button("Edit")
    end
  end

  describe "GET /events/:id" do
    before { visit event_path(event) }

    it "loads the event show page" do
      expect(page).to have_css("h1", text: "Smith & Jones Wedding")
    end

    it "has an Edit Details button" do
      expect(page).to have_button("Edit Details")
    end

    it "displays the event date" do
      expect(page).to have_text("June 15, 2026")
    end

    it "displays the theme" do
      expect(page).to have_text("Black Tie")
    end

    context "with no optional fields" do
      let!(:event) { create(:event, account: account, title: "Minimal Event", event_date: nil) }

      it "omits the date and theme lines" do
        visit event_path(event)

        expect(page).not_to have_text("Date:")
        expect(page).not_to have_text("Theme:")
      end
    end
  end

  describe "editing from the index page", js: true do
    before { visit events_path }

    it "opens the edit sheet when Edit button is clicked" do
      within("#event-row-#{event.id}") { click_button "Edit" }

      expect(page).to have_css("h3", text: "Edit Event")
      expect(page).to have_field("event_title", with: "Smith & Jones Wedding")
    end

    it "updates the event in place on success" do
      within("#event-row-#{event.id}") { click_button "Edit" }
      fill_in "event_title", with: "Updated Wedding Name"
      within("form#event-edit-form-#{event.id}") { click_button "Save Changes" }

      expect(page).to have_css("td", text: "Updated Wedding Name")
      expect(page).not_to have_css("td", text: "Smith & Jones Wedding")
    end

    it "keeps the sheet open and shows errors on failure" do
      within("#event-row-#{event.id}") { click_button "Edit" }
      fill_in "event_title", with: ""
      within("form#event-edit-form-#{event.id}") { find("input[type=submit], button[type=submit]").click }

      expect(page).to have_css("h3", text: "Edit Event")
    end
  end

  describe "editing from the show page", js: true do
    before { visit event_path(event) }

    it "opens the edit sheet when Edit Details button is clicked" do
      click_button "Edit Details"

      expect(page).to have_css("h3", text: "Edit Event")
      expect(page).to have_field("event_title", with: "Smith & Jones Wedding")
    end

    it "updates the event on success" do
      click_button "Edit Details"
      fill_in "event_title", with: "Updated Wedding Name"
      within("form#event-edit-form-#{event.id}") { click_button "Save Changes" }

      expect(page).not_to have_css("h3", text: "Edit Event")
    end

    it "keeps the sheet open and shows errors on failure" do
      click_button "Edit Details"
      fill_in "event_title", with: ""
      within("form#event-edit-form-#{event.id}") { find("input[type=submit], button[type=submit]").click }

      expect(page).to have_css("h3", text: "Edit Event")
    end
  end
end
