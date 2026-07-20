require "rails_helper"

RSpec.describe "Accounts", type: :system do
  let(:user) { create(:user) }
  let!(:account) { create(:account, name: "Wedding Co").tap { |a| a.account_users.create!(user: user, owner: true) } }

  before { sign_in_as(user) }

  describe "GET /accounts" do
    before { visit accounts_path }

    it "loads the accounts page" do
      expect(page).to have_css("h1", text: "Accounts")
    end

    it "displays the account name" do
      expect(page).to have_css("td", text: "Wedding Co")
    end

    it "has an Edit action" do
      expect(page).to have_button("Edit")
    end

    it "shows a Select button when account is not active" do
      expect(page).to have_button("Select")
    end

    context "when clicking Select" do
      it "sets the account session and shows the Selected badge" do
        click_button "Select"

        visit accounts_path
        expect(page).to have_css("td", text: "Selected")
      end
    end

    context "when the account is already selected" do
      let!(:event) { create(:event, account: account) }

      before do
        click_button "Select" # selects the account and its event
        visit accounts_path
      end

      it "keeps a Select button that returns to the account's event" do
        expect(page).to have_button("Select")

        click_button "Select"
        expect(page).to have_current_path(event_path(event))
      end
    end
  end

  describe "editing an account via the sheet", js: true do
    before { visit accounts_path }

    it "opens the Edit Account sheet and updates the account" do
      within("#account-row-#{account.id}") { click_button "Edit" }
      expect(page).to have_css("h3", text: "Edit Account")

      fill_in "account_name", with: "Renamed Wedding Co"
      within("form#account-edit-form-#{account.id}") { click_button "Update Account" }

      expect(page).to have_css("td", text: "Renamed Wedding Co")
      expect(page).not_to have_css("td", exact_text: "Wedding Co")
    end
  end
end
