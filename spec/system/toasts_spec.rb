require "rails_helper"

RSpec.describe "Toasts", type: :system, js: true do
  let(:user) { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event) { create(:event, account: account) }

  def toaster = find("#ruby-ui-toaster")

  describe "flash-backed toasts" do
    it "toasts on sign in" do
      visit new_user_session_path
      fill_in "user_email", with: user.email
      fill_in "user_password", with: "password123"
      click_button "Sign In"

      expect(toaster).to have_text("Signed in successfully.")
    end

    it "toasts on sign out" do
      sign_in_as(user)
      select_account(account)
      click_button "Sign Out"

      expect(toaster).to have_text("Signed out successfully.")
    end
  end

  describe "turbo_stream toasts" do
    before do
      sign_in_as(user)
      select_account(account)
      visit guests_path
    end

    it "toasts on a successful create" do
      click_button "Add Guest"
      fill_in "guest_first_name", with: "Alice"
      fill_in "guest_last_name", with: "Smith"
      within("form#guest-add-form") { click_button "Add Guest" }

      expect(toaster).to have_text("Guest added.")
      expect(toaster).to have_css("[data-variant=success]")
    end

    it "toasts on a failed create and keeps the sheet open" do
      existing = event.checklists.first
      visit checklists_path

      click_button "Add Checklist"
      fill_in "checklist_name", with: existing.name
      within("form#checklist-add-form") { click_button "Add Checklist" }

      expect(toaster).to have_text("Could not add checklist.")
      expect(toaster).to have_css("[data-variant=error]")
      expect(page).to have_field("checklist_name")
    end

    it "toasts on a successful delete" do
      guest = event.guests.create!(first_name: "Alice", last_name: "Smith")
      visit guests_path

      within("#guest-row-#{guest.id}") { click_button "Delete" }
      find("[role='alertdialog'] button", text: "Delete").trigger("click")

      expect(page).not_to have_css("td", text: "Alice")
      expect(toaster).to have_text("Guest deleted.")
      expect(toaster).to have_css("[data-variant=success]")
    end
  end
end
