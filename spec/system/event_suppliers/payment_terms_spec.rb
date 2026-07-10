require "rails_helper"

RSpec.describe "EventSuppliers payment terms", type: :system, js: true do
  let(:user)    { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)  { create(:event, account: account, event_date: Date.new(2026, 12, 1)) }
  let!(:supplier_category) { create(:supplier_category, event: event, name: "Florists") }

  before do
    sign_in_as(user)
    select_account(account)
  end

  it "attaches multiple nested payment terms via the Contract & Payment Terms sheet" do
    supplier = create(:event_supplier, :booked, event: event, name: "Tier 1 Florals",
                                       actual_cost: 10000, supplier_category: supplier_category)

    visit event_suppliers_path
    within("#event-supplier-row-#{supplier.id}") { click_button "Contract & Payment Terms" }

    within("form#event-supplier-contract-form-#{supplier.id}") do
      click_button "Payment Terms"
      click_button "Add Payment Term"
      click_button "Add Payment Term"
      click_button "Add Payment Term"

      payment_rows = all("[data-nested-form-target='row']")
      within(payment_rows[0]) do
        find("input[name*='[description]']").set("Reservation")
        find("select[name*='[amount_type]']").find("option[value='percentage']").select_option
        find("input[name*='[percentage]']").set("50")
        find("input[name*='[offset_value]']").set("6")
        find("select[name*='[offset_unit]']").find("option[value='months']").select_option
      end

      within(payment_rows[1]) do
        find("input[name*='[description]']").set("Interim")
        find("select[name*='[amount_type]']").find("option[value='percentage']").select_option
        find("input[name*='[percentage]']").set("25")
        find("input[name*='[offset_value]']").set("2")
        find("select[name*='[offset_unit]']").find("option[value='months']").select_option
      end
      within(payment_rows[2]) do
        find("input[name*='[description]']").set("Final")
        find("select[name*='[amount_type]']").find("option[value='percentage']").select_option
        find("input[name*='[percentage]']").set("25")
        find("input[name*='[offset_value]']").set("0")
        find("select[name*='[offset_unit]']").find("option[value='days']").select_option
      end

      click_button "Save"
    end

    expect(page).to have_css("td", text: "Tier 1 Florals")

    expect(supplier.reload.payment_terms.size).to eq(3)
    expect(supplier.payment_terms.map(&:description)).to contain_exactly("Reservation", "Interim", "Final")
  end

  it "removes a persisted payment term from the Contract & Payment Terms sheet" do
    supplier = create(:event_supplier, :booked, event: event, name: "Catering Co", actual_cost: 5000)
    create(:payment_term, payable: supplier, position: 0, description: "Deposit",
                          amount_type: :percentage, amount_value: 2500, percentage: 50,
                          offset_value: 1, offset_unit: :months, offset_direction: :before, anchor: :event_date)
    create(:payment_term, payable: supplier, position: 1, description: "Balance",
                          amount_type: :percentage, amount_value: 2500, percentage: 50,
                          offset_value: 0, offset_unit: :days, offset_direction: :before, anchor: :event_date)

    visit event_suppliers_path
    within("#event-supplier-row-#{supplier.id}") { click_button "Contract & Payment Terms" }

    within("form#event-supplier-contract-form-#{supplier.id}") do
      rows = all("[data-nested-form-target='row']")
      within(rows.last) { click_button "Remove" }
      click_button "Save"
    end

    expect(page).to have_css("td", text: "Catering Co")
    expect(supplier.reload.payment_terms.size).to eq(1)
    expect(supplier.payment_terms.first.description).to eq("Deposit")
  end

  it "toggles the percentage field and amount readonly based on amount_type" do
    supplier = create(:event_supplier, :booked, event: event, name: "Photo Co", actual_cost: 4000)

    visit event_suppliers_path
    within("#event-supplier-row-#{supplier.id}") { click_button "Contract & Payment Terms" }

    within("form#event-supplier-contract-form-#{supplier.id}") do
      click_button "Payment Terms"
      click_button "Add Payment Term"
      row = all("[data-nested-form-target='row']").first

      within(row) do
        percentage_input = find("input[name*='[percentage]']", visible: :all)
        amount_input = find("input[name*='[amount_value]']")
        amount_type_select = find("select[name*='[amount_type]']")

        expect(percentage_input).not_to be_visible
        expect(amount_input[:readonly]).to be_falsey

        amount_type_select.find("option[value='percentage']").select_option
        expect(percentage_input).to be_visible
        expect(amount_input[:readonly]).to be_truthy

        percentage_input.set("25")
        expect(amount_input.value).to eq("1000.00")

        amount_type_select.find("option[value='fixed']").select_option
        expect(percentage_input).not_to be_visible
        expect(amount_input[:readonly]).to be_falsey
      end
    end
  end
end
