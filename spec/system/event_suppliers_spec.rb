require "rails_helper"

RSpec.describe "EventSuppliers", type: :system do
  let(:user)    { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)  { create(:event, account: account) }
  let!(:supplier_category) { create(:supplier_category, name: "Florists") }

  before do
    sign_in_as(user)
    select_account(account)
  end

  describe "GET /event_suppliers" do
    context "with no suppliers" do
      before { visit event_suppliers_path }

      it "shows the empty state message" do
        expect(page).to have_text("No suppliers yet. Add your first supplier!")
      end

      it "shows the Add Supplier button" do
        expect(page).to have_button("Add Supplier")
      end
    end

    context "with existing suppliers" do
      let!(:event_supplier) { create(:event_supplier, event: event, name: "Bloom Florists", status: :prospective) }

      before { visit event_suppliers_path }

      it "displays the supplier name" do
        expect(page).to have_css("td", text: "Bloom Florists")
      end

      it "displays the status badge" do
        expect(page).to have_css("td", text: "Prospective")
      end
    end
  end

  describe "adding a supplier via the sheet", js: true do
    before { visit event_suppliers_path }

    it "opens the Add Supplier sheet and creates a supplier" do
      click_button "Add Supplier"
      expect(page).to have_css("h3", text: "Add Supplier")

      fill_in "event_supplier_name", with: "DJ Max"

      within("form#event-supplier-add-form") { click_button "Add Supplier" }

      expect(page).to have_css("td", text: "DJ Max")
    end
  end

  describe "adding a supplier with blank name", js: true do
    before { visit event_suppliers_path }

    it "keeps the sheet open and shows an error" do
      click_button "Add Supplier"
      within("form#event-supplier-add-form") { click_button "Add Supplier" }

      expect(page).to have_css("h3", text: "Add Supplier")
    end
  end

  describe "editing a supplier via the sheet", js: true do
    let!(:event_supplier) { create(:event_supplier, event: event, name: "Old Florists", status: :prospective) }

    before { visit event_suppliers_path }

    it "opens the Edit sheet and updates the supplier" do
      within("#event-supplier-row-#{event_supplier.id}") { click_button "Edit" }
      expect(page).to have_css("h3", text: "Edit Supplier")

      fill_in "event_supplier_name", with: "New Florists"
      within("form#event-supplier-edit-form-#{event_supplier.id}") { click_button "Update Supplier" }

      expect(page).to have_css("td", text: "New Florists")
      expect(page).not_to have_css("td", exact_text: "Old Florists")
    end
  end

  describe "editing a supplier with blank name", js: true do
    let!(:event_supplier) { create(:event_supplier, event: event, name: "Old Florists", status: :prospective) }

    before { visit event_suppliers_path }

    it "keeps the sheet open" do
      within("#event-supplier-row-#{event_supplier.id}") { click_button "Edit" }
      fill_in "event_supplier_name", with: ""
      within("form#event-supplier-edit-form-#{event_supplier.id}") { click_button "Update Supplier" }

      expect(page).to have_css("h3", text: "Edit Supplier")
    end
  end

  describe "deleting a supplier", js: true do
    let!(:event_supplier) { create(:event_supplier, event: event, name: "Teardown Supplier") }

    before { visit event_suppliers_path }

    it "removes the supplier row" do
      within("#event-supplier-row-#{event_supplier.id}") { click_button "Delete" }
      find("[role='alertdialog'] button", text: "Delete").trigger("click")

      expect(page).not_to have_css("td", text: "Teardown Supplier")
    end

    context "when it is the last supplier" do
      it "shows the empty state after deletion" do
        within("#event-supplier-row-#{event_supplier.id}") { click_button "Delete" }
        find("[role='alertdialog'] button", text: "Delete").trigger("click")

        expect(page).to have_text("No suppliers yet. Add your first supplier!")
      end
    end
  end
end
