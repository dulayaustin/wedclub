require "rails_helper"

RSpec.describe "SupplierCategories", type: :system do
  let(:user) { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event) { create(:event, account: account) }
  # Event auto-creates the SupplierCategory::DEFAULT_CATEGORIES via after_create callback
  let(:category) { event.supplier_categories.find_by!(name: "Florist") }

  before do
    sign_in_as(user)
    select_account(account) # redirects to event show, setting event session
  end

  describe "GET /supplier_categories" do
    before { visit supplier_categories_path }

    it "loads the supplier categories page" do
      expect(page).to have_css("h1", text: "Supplier Categories")
    end

    it "has an Add Category button" do
      expect(page).to have_button("Add Category")
    end

    it "displays the default category names" do
      expect(page).to have_css("td", text: "Florist")
      expect(page).to have_css("td", text: "Catering")
    end

    it "has Edit and Delete actions" do
      expect(page).to have_button("Edit")
      expect(page).to have_button("Delete")
    end

    context "with no categories" do
      before do
        event.supplier_categories.destroy_all
        visit supplier_categories_path
      end

      it "shows the empty state message" do
        expect(page).to have_text("No supplier categories yet. Add your first category!")
      end
    end
  end

  describe "adding a supplier category via the sheet", js: true do
    before { visit supplier_categories_path }

    it "opens the Add Supplier Category sheet and creates a category" do
      click_button "Add Category"
      expect(page).to have_css("h3", text: "Add Supplier Category")

      fill_in "supplier_category_name", with: "Photographers"
      within("form#supplier-category-add-form") { click_button "Add Category" }

      expect(page).to have_css("td", text: "Photographers")
    end

    context "with blank name" do
      it "keeps the sheet open with an error" do
        click_button "Add Category"
        fill_in "supplier_category_name", with: ""
        within("form#supplier-category-add-form") do
          find("input[type=submit], button[type=submit]").click
        end

        expect(page).to have_css("h3", text: "Add Supplier Category")
      end
    end
  end

  describe "editing a supplier category via the sheet", js: true do
    before { visit supplier_categories_path }

    it "opens the Edit Supplier Category sheet and updates the category" do
      within("#supplier-category-row-#{category.id}") { click_button "Edit" }
      expect(page).to have_css("h3", text: "Edit Supplier Category")

      fill_in "supplier_category_name", with: "Floral Designers"
      within("form#supplier-category-edit-form-#{category.id}") { click_button "Update Category" }

      expect(page).to have_css("td", text: "Floral Designers")
      expect(page).not_to have_css("td", exact_text: "Florist")
    end
  end

  describe "deleting a supplier category", js: true do
    it "removes the category row" do
      visit supplier_categories_path

      within("#supplier-category-row-#{category.id}") { click_button "Delete" }
      find("[role='alertdialog'] button", text: "Delete").trigger("click")

      expect(page).not_to have_css("td", exact_text: "Florist")
    end
  end
end
