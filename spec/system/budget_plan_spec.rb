require "rails_helper"

RSpec.describe "BudgetPlan", type: :system do
  let(:user) { create(:user) }
  let!(:account) { create(:account, currency: "PHP").tap { |record| record.account_users.create!(user: user) } }
  let!(:event) { create(:event, account: account) }

  before do
    sign_in_as(user)
    select_account(account)
  end

  describe "GET /budget_plan" do
    it "shows the empty state and a Set Budget action" do
      visit budget_plan_path

      expect(page).to have_text("No budget lines yet.")
      expect(page).to have_button("Set Budget")
      expect(page).to have_text("Not set")
    end

    it "tells first-time users the feature is optional and links to the alternative" do
      visit budget_plan_path

      expect(page).to have_text("Budgeting is optional.")
      expect(page).to have_link("Financial Report", href: financial_report_path)
    end

    it "links the optional note through to the Financial Report" do
      visit budget_plan_path

      within("#budget-plan-body") { click_link "Financial Report" }

      expect(page).to have_current_path(financial_report_path)
    end

    it "drops the optional note once a budget line exists" do
      create(:budget_item, event: event, venue_role: :ceremony, allocated_cost: 100_000)

      visit budget_plan_path

      expect(page).to have_text("Ceremony venue")
      expect(page).to have_no_text("Budgeting is optional.")
    end

    it "lists booked spend that has no budget line as unbudgeted" do
      photography = create(:supplier_category, event: event, name: "Photography")
      create(:event_supplier, event: event, supplier_category: photography, name: "Snap Co",
        status: :booked, booked_at: Time.current, actual_cost: 12_000)

      visit budget_plan_path

      expect(page).to have_text("Photography")
      expect(page).to have_text("Unbudgeted")
    end

    it "hides shortlisted quotes until the filter includes them" do
      photography = create(:supplier_category, event: event, name: "Photography")
      create(:event_supplier, event: event, supplier_category: photography, name: "Snap Co", actual_cost: 12_000)

      visit budget_plan_path
      expect(page).to have_no_text("₱12,000.00")

      visit budget_plan_path(status: "all")
      expect(page).to have_text("₱12,000.00")
    end
  end

  describe "setting the total budget", js: true do
    it "saves the ceiling and refreshes the summary in place" do
      visit budget_plan_path

      click_button "Set Budget"
      within("form#budget-plan-total-budget-form") do
        fill_in "event_total_budget", with: "500000"
        click_button "Save Budget"
      end

      expect(page).to have_text("₱500,000.00")
      expect(page).to have_button("Edit Budget")
      expect(event.reload.total_budget).to eq(500_000)
    end
  end

  describe "adding a budget line", js: true do
    let!(:photography) { create(:supplier_category, event: event, name: "Photography") }

    before { event.update!(total_budget: 500_000) }

    it "allocates budget to a supplier category and updates the totals" do
      visit budget_plan_path

      click_button "Add Budget Line"
      within("form#budget-item-add-form") do
        find("input#budget_item_subject", visible: false).set("supplier_category:#{photography.id}")
        fill_in "budget_item_allocated_cost", with: "80000"
        click_button "Add Budget Line"
      end

      expect(page).to have_text("Photography")
      expect(page).to have_text("₱80,000.00")
      expect(page).to have_text("₱420,000.00 left to allocate")

      budget_item = event.budget_items.sole
      expect(budget_item.supplier_category).to eq(photography)
      expect(budget_item.allocated_cost).to eq(80_000)
    end

    it "drops an already-budgeted category from the subject list" do
      visit budget_plan_path

      click_button "Add Budget Line"
      within("form#budget-item-add-form") do
        find("input#budget_item_subject", visible: false).set("supplier_category:#{photography.id}")
        fill_in "budget_item_allocated_cost", with: "80000"
        click_button "Add Budget Line"
      end
      expect(page).to have_text("₱80,000.00")

      click_button "Add Budget Line"
      within("form#budget-item-add-form") do
        expect(page).to have_no_css("[role='option'][data-value='supplier_category:#{photography.id}']", visible: :all)
      end
    end

    it "keeps the sheet open and shows an error when the allocation is blank" do
      visit budget_plan_path

      click_button "Add Budget Line"
      within("form#budget-item-add-form") do
        find("input#budget_item_subject", visible: false).set("venue_role:ceremony")
        find("input#budget_item_allocated_cost").set("")
        click_button "Add Budget Line"
      end

      expect(page).to have_css("form#budget-item-add-form")
      expect(event.budget_items).to be_empty
    end
  end

  describe "the status filter", js: true do
    let!(:photography) { create(:supplier_category, event: event, name: "Photography") }

    it "keeps the active filter after adding a budget line" do
      create(:event_supplier, event: event, supplier_category: photography, name: "Snap Co", actual_cost: 12_000)

      visit budget_plan_path(status: "all")

      click_button "Add Budget Line"
      within("form#budget-item-add-form") do
        find("input#budget_item_subject", visible: false).set("supplier_category:#{photography.id}")
        fill_in "budget_item_allocated_cost", with: "20000"
        click_button "Add Budget Line"
      end

      expect(page).to have_text("₱20,000.00")
      expect(page).to have_text("₱12,000.00")
    end
  end

  describe "on a mobile viewport", js: true do
    let!(:photography) { create(:supplier_category, event: event, name: "Photography") }

    before do
      page.driver.resize_window_to(page.driver.current_window_handle, 390, 760)
      visit budget_plan_path
    end

    it "collapses the actions into a dropdown" do
      expect(page).to have_no_button("Add Budget Line")
      expect(page).to have_button("Budget actions")
    end

    it "adds a budget line through the dropdown" do
      click_button "Budget actions"
      click_button "Add Budget Line"

      within("form#budget-item-add-form") do
        find("input#budget_item_subject", visible: false).set("supplier_category:#{photography.id}")
        fill_in "budget_item_allocated_cost", with: "80000"
        click_button "Add Budget Line"
      end

      expect(page).to have_text("Photography")
      expect(event.budget_items.sole.allocated_cost).to eq(80_000)
    end

    it "renders server-side errors inside the sheet opened from the dropdown" do
      create(:budget_item, event: event, venue_role: nil, supplier_category: photography, allocated_cost: 10_000)
      visit budget_plan_path

      click_button "Budget actions"
      click_button "Add Budget Line"

      within("form#budget-item-add-form") do
        find("input#budget_item_subject", visible: false).set("supplier_category:#{photography.id}")
        fill_in "budget_item_allocated_cost", with: "80000"
        click_button "Add Budget Line"

        expect(page).to have_text("has already been taken")
      end

      expect(event.budget_items.count).to eq(1)
    end

    it "sets the total budget through the dropdown" do
      click_button "Budget actions"
      click_button "Set Budget"

      within("form#budget-plan-total-budget-form") do
        fill_in "event_total_budget", with: "500000"
        click_button "Save Budget"
      end

      expect(event.reload.total_budget).to eq(500_000)
    end
  end

  describe "deleting a budget line", js: true do
    let!(:budget_item) { create(:budget_item, event: event, venue_role: :ceremony, allocated_cost: 100_000) }

    it "removes the line and recomputes the totals" do
      visit budget_plan_path
      expect(page).to have_text("Ceremony venue")

      click_button "Delete budget line"
      find("[role='alertdialog'] button", text: "Delete").trigger("click")

      expect(page).to have_text("No budget lines yet.")
      expect(event.budget_items).to be_empty
    end
  end
end
