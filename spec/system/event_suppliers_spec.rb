require "rails_helper"

RSpec.describe "EventSuppliers", type: :system do
  let(:user)    { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)  { create(:event, account: account) }
  let!(:supplier_category) { create(:supplier_category, event: event, name: "Florists") }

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

    it "opens the Add Supplier sheet and lands on the new supplier's show page" do
      click_button "Add Supplier"
      expect(page).to have_css("h2", text: "Add Supplier")

      fill_in "event_supplier_name", with: "DJ Max"

      within("form#event-supplier-add-form") { click_button "Add Supplier" }

      expect(page).to have_css("h1", text: "DJ Max")
      expect(page).to have_current_path(event_supplier_path(EventSupplier.order(:created_at).last))
    end

    it "picks a category by searching the category combobox" do
      click_button "Add Supplier"
      fill_in "event_supplier_name", with: "Petal Studio"

      find("button[role='combobox']", text: "Select a category").click
      find("[role='dialog'] input[role='combobox']").fill_in(with: "flor")
      find("[role='option']", exact_text: "Florist").click
      expect(page).to have_css("button[role='combobox']", text: "Florist")

      within("form#event-supplier-add-form") { click_button "Add Supplier" }

      expect(page).to have_css("h1", text: "Petal Studio")
      expect(event.event_suppliers.find_by!(name: "Petal Studio").supplier_category.name).to eq("Florist")
    end

    it "refetches a blank form when the sheet is reopened" do
      click_button "Add Supplier"
      fill_in "event_supplier_name", with: "DJ Max"

      click_button "Close"
      expect(page).not_to have_field("event_supplier_name")

      click_button "Add Supplier"
      expect(page).to have_field("event_supplier_name", with: "")
    end
  end

  describe "adding a supplier with blank name", js: true do
    before { visit event_suppliers_path }

    it "keeps the sheet open and shows an error" do
      click_button "Add Supplier"
      within("form#event-supplier-add-form") { click_button "Add Supplier" }

      expect(page).to have_css("h2", text: "Add Supplier")
    end
  end

  describe "editing a supplier via the sheet", js: true do
    let!(:event_supplier) { create(:event_supplier, event: event, name: "Old Florists", status: :prospective, actual_cost: 20_000) }

    before { visit event_suppliers_path }

    it "opens the Edit sheet and updates the supplier" do
      within("#event-supplier-row-#{event_supplier.id}") { click_button "Edit" }
      expect(page).to have_css("h2", text: "Edit Supplier")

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

      expect(page).to have_css("h2", text: "Edit Supplier")
    end
  end

  describe "booking and cancelling from the show page", js: true do
    context "when prospective" do
      let!(:event_supplier) { create(:event_supplier, event: event, name: "Bloom Florists", status: :prospective, actual_cost: 20_000) }

      before { visit event_supplier_path(event_supplier) }

      it "shows a Book button that marks the supplier booked" do
        expect(page).to have_no_button("Contract & Payment Terms")

        click_button "Book"

        expect(page).to have_css("#event-supplier-header-#{event_supplier.id}", text: "Booked")
        expect(page).to have_button("Contract & Payment Terms")
        expect(event_supplier.reload.status).to eq("booked")
        expect(event_supplier.booked_at).not_to be_nil
      end
    end

    context "when prospective without an actual cost" do
      let!(:event_supplier) { create(:event_supplier, event: event, name: "Bloom Florists", status: :prospective, actual_cost: nil) }

      before { visit event_supplier_path(event_supplier) }

      it "disables the Book button" do
        expect(page).to have_button("Book", disabled: true)
      end
    end

    context "when booked" do
      let!(:event_supplier) do
        create(:event_supplier, event: event, name: "Bloom Florists",
                                status: :booked, booked_at: 2.days.ago, actual_cost: 20_000)
      end

      before { visit event_supplier_path(event_supplier) }

      it "offers Cancel Booking in the actions menu and cancels after confirmation" do
        click_button "Actions"
        click_button "Cancel Booking"
        find("[role='alertdialog'] button", text: "Cancel booking").trigger("click")

        expect(page).to have_css("#event-supplier-header-#{event_supplier.id}", text: "Cancelled")
        expect(event_supplier.reload.status).to eq("cancelled")
        expect(event_supplier.cancelled_at).not_to be_nil
      end

      it "surfaces Contract & Payment Terms as a header button" do
        within("#event-supplier-header-#{event_supplier.id}") do
          click_button "Contract & Payment Terms"
        end

        expect(page).to have_css("h2", text: "Contract & Payment Terms")
      end
    end
  end

  describe "the show page actions menu", js: true do
    context "when booked" do
      let!(:event_supplier) do
        create(:event_supplier, event: event, name: "Bloom Florists",
                                status: :booked, booked_at: 2.days.ago, actual_cost: 20_000)
      end

      before { visit event_supplier_path(event_supplier) }

      it "opens the relocated sheets from the dropdown" do
        click_button "Actions"
        click_button "Contact Persons"

        expect(page).to have_css("h2", text: "Contact Persons")
      end

      it "offers Cancel Booking instead of Delete" do
        click_button "Actions"

        expect(page).to have_button("Cancel Booking")
        expect(page).not_to have_button("Delete")
      end
    end

    context "when prospective" do
      let!(:event_supplier) { create(:event_supplier, event: event, name: "Bloom Florists") }

      before { visit event_supplier_path(event_supplier) }

      it "deletes the supplier and returns to the index" do
        click_button "Actions"
        click_button "Delete"
        find("[role='alertdialog'] button", text: "Delete").trigger("click")

        expect(page).to have_current_path(event_suppliers_path)
        expect(page).not_to have_css("td", text: "Bloom Florists")
        expect(EventSupplier.exists?(event_supplier.id)).to be(false)
      end
    end
  end

  describe "editable booked_at via the sheet", js: true do
    context "when prospective" do
      let!(:event_supplier) { create(:event_supplier, event: event, name: "Bloom Florists", status: :prospective) }

      before { visit event_suppliers_path }

      it "does not show the booked_at field" do
        within("#event-supplier-row-#{event_supplier.id}") { click_button "Edit" }
        expect(page).to have_css("h2", text: "Edit Supplier")

        expect(page).not_to have_field("event_supplier_booked_at", visible: true)
      end
    end

    context "when already booked" do
      let!(:event_supplier) do
        create(:event_supplier, event: event, name: "Bloom Florists",
                                status: :booked, booked_at: 2.days.ago, actual_cost: 20_000)
      end

      before { visit event_suppliers_path }

      it "shows the booked_at field and persists a new date" do
        within("#event-supplier-row-#{event_supplier.id}") { click_button "Edit" }
        form = "form#event-supplier-edit-form-#{event_supplier.id}"

        expect(page).to have_field("event_supplier_booked_at", visible: true)

        find("#event_supplier_booked_at").set(Date.new(2024, 3, 15))
        within(form) { click_button "Update Supplier" }

        expect(page).to have_css("td", text: "Bloom Florists")
        expect(event_supplier.reload.booked_at.to_date).to eq(Date.new(2024, 3, 15))
        expect(event_supplier.status).to eq("booked")
      end
    end
  end

  describe "sorting the suppliers table" do
    let!(:apex) do
      create(:event_supplier, event: event, name: "Apex Catering",
                              supplier_category: nil, actual_cost: 90_000,
                              created_at: 2.days.ago)
    end
    let!(:zenith) do
      create(:event_supplier, event: event, name: "Zenith Blooms",
                              supplier_category: supplier_category, actual_cost: 5_000,
                              created_at: 1.day.ago)
    end

    before { visit event_suppliers_path }

    def first_supplier_name
      page.first("tbody tr td:first-child").text
    end

    it "lists the newest supplier first by default" do
      expect(first_supplier_name).to include("Zenith Blooms")
      expect(page).to have_css('th[aria-sort="none"]', count: 4)
    end

    it "sorts ascending on the first click of a heading" do
      click_link "Name"

      expect(first_supplier_name).to include("Apex Catering")
      expect(page).to have_css('th[aria-sort="ascending"]', text: "Name")
    end

    it "toggles to descending on a second click" do
      click_link "Name"
      click_link "Name"

      expect(first_supplier_name).to include("Zenith Blooms")
      expect(page).to have_css('th[aria-sort="descending"]', text: "Name")
    end

    it "marks only the clicked heading as active" do
      click_link "Cost"

      expect(page).to have_css('th[aria-sort="ascending"]', count: 1)
      expect(page).to have_css('th[aria-sort="none"]', count: 3)
      expect(page).to have_css('th[aria-sort="ascending"] svg')
    end

    it "moves the active heading when another column is clicked" do
      click_link "Name"
      click_link "Cost"

      expect(page).to have_css('th[aria-sort="none"]', text: "Name")
      expect(page).to have_css('th[aria-sort="ascending"]', text: "Cost")
    end

    it "keeps the chosen sort when returning to the index" do
      click_link "Name"
      expect(first_supplier_name).to include("Apex Catering")

      visit event_supplier_path(zenith)
      visit event_suppliers_path

      expect(first_supplier_name).to include("Apex Catering")
      expect(page).to have_css('th[aria-sort="ascending"]', text: "Name")
    end

    it "clears the sort on the third click of the same heading" do
      click_link "Name"
      click_link "Name"
      expect(page).to have_css('th[aria-sort="descending"]', text: "Name")

      click_link "Name"

      expect(page).to have_css('th[aria-sort="none"]', count: 4)
      expect(first_supplier_name).to include("Zenith Blooms")
      expect(user.reload.sort_preferences).to eq({})
    end

    it "keeps suppliers without a category last in both directions" do
      click_link "Category"
      expect(page.all("tbody tr td:first-child").last.text).to include("Apex Catering")

      click_link "Category"
      expect(page.all("tbody tr td:first-child").last.text).to include("Apex Catering")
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
