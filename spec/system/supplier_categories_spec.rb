require "rails_helper"

RSpec.describe "SupplierCategories", type: :system do
  let(:user) { create(:user) }

  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user, owner: true) } }

  before do
    sign_in_as(user)
    select_account(account)
  end

  describe "GET /supplier_categories" do
    context "with no supplier categories" do
      before { visit supplier_categories_path }

      it "loads the supplier categories page" do
        expect(page).to have_css("h1", text: "Supplier Categories")
      end

      it "has an Add Category button" do
        expect(page).to have_button("Add Category")
      end

      it "shows the empty state message" do
        expect(page).to have_text("No supplier categories yet. Add your first category!")
      end
    end

    context "with existing supplier categories" do
      let!(:category) { create(:supplier_category, name: "Florists", status: :active) }

      before { visit supplier_categories_path }

      it "displays the category name" do
        expect(page).to have_css("td", text: "Florists")
      end

      it "displays the status badge" do
        expect(page).to have_css("td", text: "Active")
      end

      it "has Edit and Delete actions" do
        expect(page).to have_button("Edit")
        expect(page).to have_button("Delete")
      end
    end
  end

  describe "adding a supplier category via the sheet", js: true do
    before { visit supplier_categories_path }

    it "opens the Add Supplier Category sheet and creates a category" do
      click_button "Add Category"
      expect(page).to have_css("h3", text: "Add Supplier Category")

      fill_in "supplier_category_name", with: "Photographers"
      find('input[name="supplier_category[status]"]', visible: :all).set("active")
      within("form#supplier-category-add-form") { click_button "Add Category" }

      expect(page).to have_css("td", text: "Photographers")
    end

    context "with missing name" do
      it "keeps the sheet open with an error" do
        click_button "Add Category"
        find('input[name="supplier_category[status]"]', visible: :all).set("active")
        within("form#supplier-category-add-form") do
          find("input[type=submit], button[type=submit]").click
        end

        expect(page).to have_css("h3", text: "Add Supplier Category")
      end
    end
  end

  describe "editing a supplier category via the sheet", js: true do
    let!(:category) { create(:supplier_category, name: "Old Florists", status: :active) }

    before { visit supplier_categories_path }

    it "opens the Edit Supplier Category sheet and updates the category" do
      within("#supplier-category-row-#{category.id}") { click_button "Edit" }
      expect(page).to have_css("h3", text: "Edit Supplier Category")

      fill_in "supplier_category_name", with: "New Florists"
      within("form#supplier-category-edit-form-#{category.id}") { click_button "Update Category" }

      expect(page).to have_css("td", text: "New Florists")
      expect(page).not_to have_css("td", exact_text: "Old Florists")
    end

    context "with blank name" do
      it "keeps the sheet open with an error" do
        within("#supplier-category-row-#{category.id}") { click_button "Edit" }
        fill_in "supplier_category_name", with: ""
        within("form#supplier-category-edit-form-#{category.id}") do
          find("input[type=submit], button[type=submit]").click
        end

        expect(page).to have_css("h3", text: "Edit Supplier Category")
      end
    end
  end

  describe "deleting a supplier category", js: true do
    let!(:category) { create(:supplier_category, name: "Teardown Category", status: :active) }

    it "deletes the category row" do
      visit supplier_categories_path
      expect(page).to have_css("td", text: "Teardown Category")

      within("#supplier-category-row-#{category.id}") { click_button "Delete" }
      find("[role='alertdialog'] button", text: "Delete").trigger("click")

      expect(page).not_to have_css("td", text: "Teardown Category")
    end

    context "when it is the last category" do
      it "shows the empty state after deletion" do
        visit supplier_categories_path

        within("#supplier-category-row-#{category.id}") { click_button "Delete" }
        find("[role='alertdialog'] button", text: "Delete").trigger("click")

        expect(page).to have_text("No supplier categories yet. Add your first category!")
      end
    end
  end
end
