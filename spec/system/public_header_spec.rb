require "rails_helper"

RSpec.describe "Public header navigation", type: :system, js: true do
  def site_menu_button = find_button("Site menu", visible: :all)

  context "on desktop" do
    before do
      resize_window(1280, 800)
      visit root_path
    end

    it "shows the site links inline and hides the hamburger" do
      within("nav[aria-label='Site']") do
        expect(page).to have_link("Contact Us", href: contact_path)
      end
      expect(site_menu_button).not_to be_visible
    end

    it "keeps the account actions as buttons" do
      within("header") do
        expect(page).to have_link("Sign In", href: new_user_session_path)
        expect(page).to have_link("Get Started", href: new_user_registration_path)
      end
    end
  end

  context "on mobile" do
    before do
      resize_window(390, 800)
      visit root_path
    end

    it "hides the site links behind the hamburger" do
      expect(page).to have_no_css("nav[aria-label='Site'] > a", text: "Contact Us")
      expect(page).to have_no_css("[role=menuitem]", text: "Contact Us")

      click_button "Site menu"

      expect(page).to have_css("[role=menuitem]", text: "Contact Us")
    end

    it "navigates to a site link from the hamburger" do
      click_button "Site menu"
      find("[role=menuitem]", text: "Contact Us").click

      expect(page).to have_current_path(contact_path)
    end

    it "keeps the account actions visible" do
      within("header") do
        expect(page).to have_link("Sign In", href: new_user_session_path)
        expect(page).to have_link("Get Started", href: new_user_registration_path)
      end
    end

    it "lists the site links in a navigation landmark" do
      click_button "Site menu"

      within("nav[aria-label='Site']") do
        expect(page).to have_css("[role=menuitem]", text: "Contact Us")
      end
    end
  end

  context "on mobile when signed in" do
    let(:user) { create(:user) }
    let!(:account) { create(:account).tap { |account| account.account_users.create!(user: user) } }
    let!(:event) { create(:event, account: account) }

    before do
      resize_window(390, 800)
      sign_in_as(user)
      visit root_path
    end

    it "opens the site menu and the account menu independently" do
      click_button "Site menu"

      expect(page).to have_css("[role=menuitem]", text: "Contact Us")
      expect(page).to have_no_link("Open App")

      click_button "Account menu"

      expect(page).to have_link("Open App")
      expect(page).to have_no_css("[role=menuitem]", text: "Contact Us")
    end
  end
end
