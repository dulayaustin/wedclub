require "rails_helper"

RSpec.describe "Guests", type: :system do
  let(:user) { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event) { create(:event, account: account) }

  before do
    sign_in_as(user)
    select_account(account) # redirects to event show, setting event session
  end

  describe "GET /guests" do
    context "with existing guests" do
      let!(:guest) { event.guests.create!(first_name: "Alice", last_name: "Smith") }

      before { visit guests_path }

      it "loads the guest list page" do
        expect(page).to have_css("h1", text: "Guest List")
      end

      it "has an Add Guest button" do
        expect(page).to have_button("Add Guest")
      end

      it "displays the guest's name" do
        expect(page).to have_css("td", text: "Alice")
        expect(page).to have_css("td", text: "Smith")
      end
    end

    context "with no guests" do
      before { visit guests_path }

      it "shows the empty state message" do
        expect(page).to have_text("No guests yet. Add your first guest!")
      end
    end
  end

  describe "rsvp" do
    let!(:attending_guest) { create(:guest, :attending, event: event, first_name: "Ada", last_name: "Attending") }
    let!(:silent_guest) { create(:guest, event: event, first_name: "Pat", last_name: "Silent") }

    it "filters down to guests who have not replied" do
      visit guests_path
      click_link "No reply"

      expect(page).to have_css("td", text: "Silent")
      expect(page).to have_no_css("td", text: "Attending")
    end

    it "records a reply and updates the filter counts", js: true do
      visit guests_path
      expect(page).to have_css("#guest-count-attending", text: "1")
      expect(page).to have_css("#guest-count-no_reply", text: "1")

      within("#guest-row-#{silent_guest.id}") { click_button "Attending" }

      expect(page).to have_css("#guest-count-attending", text: "2")
      expect(page).to have_css("#guest-count-no_reply", text: "0")
      expect(silent_guest.reload).to be_rsvp_attending
    end

    it "records a decline", js: true do
      visit guests_path

      within("#guest-row-#{silent_guest.id}") { click_button "Declined" }

      expect(page).to have_css("#guest-count-declined", text: "1")
      expect(silent_guest.reload).to be_rsvp_declined
    end

    it "takes a reply back", js: true do
      visit guests_path

      within("#guest-row-#{attending_guest.id}") { click_button "No reply" }

      expect(page).to have_css("#guest-count-attending", text: "0")
      expect(attending_guest.reload).to be_rsvp_no_reply
      expect(attending_guest.rsvp_at).to be_nil
    end
  end

  describe "adding a guest via the sheet", js: true do
    before { visit guests_path }

    it "opens the Add Guest sheet and creates a guest" do
      click_button "Add Guest"
      expect(page).to have_css("h3", text: "Add Guest")

      fill_in "guest_first_name", with: "Bob"
      fill_in "guest_last_name", with: "Jones"
      within("form#guest-add-form") { click_button "Add Guest" }

      expect(page).to have_css("td", text: "Bob")
      expect(page).to have_css("td", text: "Jones")
    end
  end
end
