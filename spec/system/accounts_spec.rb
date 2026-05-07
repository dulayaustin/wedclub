require "rails_helper"

RSpec.describe "Accounts", type: :system do
  let(:user) { create(:user) }
  let!(:account) { create(:account, name: "Wedding Co").tap { |a| a.account_users.create!(user: user) } }

  before { sign_in_as(user) }

  describe "GET /accounts" do
    before { visit accounts_path }

    it "loads the accounts page" do
      expect(page).to have_css("h1", text: "Accounts")
    end

    it "has a New Account button" do
      expect(page).to have_button("New Account")
    end

    it "displays the account name" do
      expect(page).to have_css("td", text: "Wedding Co")
    end

    it "has Edit and Delete actions" do
      expect(page).to have_button("Edit")
      expect(page).to have_button("Delete")
    end

    it "shows a Select button when account is not active" do
      expect(page).to have_button("Select")
    end

    context "when clicking Select" do
      it "sets the account session and shows the Selected badge" do
        click_button "Select"

        visit accounts_path
        expect(page).to have_css("td", text: "Selected")
        expect(page).not_to have_button("Select")
      end
    end
  end

  describe "adding an account via the sheet", js: true do
    before { visit accounts_path }

    it "opens the New Account sheet and creates an account" do
      click_button "New Account"
      expect(page).to have_css("h3", text: "New Account")

      fill_in "account_name", with: "New Wedding Account"
      within("form#account-add-form") { click_button "Create Account" }

      expect(page).to have_css("td", text: "New Wedding Account")
    end

    context "with blank name" do
      it "keeps the sheet open with an error" do
        click_button "New Account"
        fill_in "account_name", with: ""
        within("form#account-add-form") { find("input[type=submit], button[type=submit]").click }

        expect(page).to have_css("h3", text: "New Account")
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

  describe "deleting an account via the sheet", js: true do
    let!(:other_account) { create(:account, name: "Other Account").tap { |a| a.account_users.create!(user: user) } }

    before { visit accounts_path }

    it "removes the account row" do
      within("#account-row-#{other_account.id}") { click_button "Delete" }
      find("[role='alertdialog'] button", text: "Delete").trigger("click")

      expect(page).not_to have_css("td", exact_text: "Other Account")
    end
  end
end
