require "rails_helper"

RSpec.describe "Guest Categories", type: :system do
  let(:user) { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event) { create(:event, account: account) }
  # Event auto-creates "Family", "Friends", "Workmates" via after_create callback
  let(:category) { event.guest_categories.find_by!(name: "Family") }

  before do
    sign_in_as(user)
    select_account(account) # redirects to event show, setting event session
  end

  describe "GET /guest_categories" do
    before { visit guest_categories_path }

    it "loads the guest categories page" do
      expect(page).to have_css("h1", text: "Guest Categories")
    end

    it "has an Add Category button" do
      expect(page).to have_button("Add Category")
    end

    it "displays the default category names" do
      expect(page).to have_css("td", text: "Family")
      expect(page).to have_css("td", text: "Friends")
    end

    it "has Edit and Delete actions" do
      expect(page).to have_button("Edit")
      expect(page).to have_button("Delete")
    end

    context "when deleting a category", js: true do
      it "removes the category row" do
        within("#guest-category-row-#{category.id}") { click_button "Delete" }
        find("[role='alertdialog'] button", text: "Delete").trigger("click")

        expect(page).not_to have_css("td", exact_text: "Family")
      end
    end

    context "with no categories" do
      before do
        event.guest_categories.destroy_all
        visit guest_categories_path
      end

      it "shows the empty state message" do
        expect(page).to have_text("No guest categories yet. Add your first category!")
      end
    end
  end

  describe "adding a category via the sheet", js: true do
    before { visit guest_categories_path }

    it "opens the Add Category sheet and creates a category" do
      click_button "Add Category"
      expect(page).to have_css("h3", text: "Add Guest Category")

      fill_in "guest_category_name", with: "VIP"
      within("form#guest-category-add-form") { click_button "Add Category" }

      expect(page).to have_css("td", text: "VIP")
    end

    context "with blank name" do
      it "keeps the sheet open with an error" do
        click_button "Add Category"
        fill_in "guest_category_name", with: ""
        within("form#guest-category-add-form") { find("input[type=submit], button[type=submit]").click }

        expect(page).to have_css("h3", text: "Add Guest Category")
      end
    end
  end

  describe "editing a category via the sheet", js: true do
    before { visit guest_categories_path }

    it "opens the Edit Category sheet and updates the category" do
      within("#guest-category-row-#{category.id}") { click_button "Edit" }
      expect(page).to have_css("h3", text: "Edit Guest Category")

      fill_in "guest_category_name", with: "Close Family"
      within("form#guest-category-edit-form-#{category.id}") { click_button "Update Category" }

      expect(page).to have_css("td", text: "Close Family")
      expect(page).not_to have_css("td", exact_text: "Family")
    end
  end
end
