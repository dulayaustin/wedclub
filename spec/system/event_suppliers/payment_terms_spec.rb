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

  def open_contract_sheet(supplier)
    visit event_supplier_path(supplier)
    open_contract_sheet_from_show
  end

  def open_contract_sheet_from_show
    click_button "Actions"
    click_button "Contract & Payment Terms"
  end

  def close_contract_sheet
    find("button[data-action*='ruby-ui--sheet-content#close']").click
    expect(page).to have_no_css("[data-controller~='ruby-ui--sheet-content']")
  end

  it "adds payment terms via the Add Payment Term modal" do
    supplier = create(:event_supplier, :booked, event: event, name: "Tier 1 Florals",
                                       actual_cost: 10000, supplier_category: supplier_category)
    open_contract_sheet(supplier)

    # First term: percentage of actual cost
    within("#payment-terms-list-supplier-#{supplier.id}") { click_button "Add Payment Term" }
    within("form#payment-term-form-new-supplier-#{supplier.id}") do
      find("input[name*='[description]']").set("Reservation")
      find("select[name*='[amount_type]']").find("option[value='percentage']").select_option
      find("input[name*='[percentage]']").set("50")
      click_button "Add Payment Term"
    end
    expect(page).to have_css("#payment-terms-list-supplier-#{supplier.id}", text: "Reservation")

    # Second term: fixed amount
    within("#payment-terms-list-supplier-#{supplier.id}") { click_button "Add Payment Term" }
    within("form#payment-term-form-new-supplier-#{supplier.id}") do
      find("input[name*='[description]']").set("Balance")
      find("input[name*='[amount_value]']").set("5000")
      click_button "Add Payment Term"
    end
    expect(page).to have_css("#payment-terms-list-supplier-#{supplier.id}", text: "Balance")

    expect(supplier.reload.payment_terms.size).to eq(2)
    expect(supplier.payment_terms.map(&:description)).to contain_exactly("Reservation", "Balance")
    reservation = supplier.payment_terms.find_by(description: "Reservation")
    expect(reservation.absolute_amount).to eq(5000) # 50% of 10,000
  end

  it "lists payment terms by due date rather than insertion order" do
    supplier = create(:event_supplier, :booked, event: event, name: "Chronology Cakes", actual_cost: 10000)
    create(:payment_term, payable: supplier, description: "Balance", amount_type: :fixed, amount_value: 5000,
                          offset_value: 7, offset_unit: :days, offset_direction: :after, anchor: :event_date)
    create(:payment_term, payable: supplier, description: "Reservation", amount_type: :fixed, amount_value: 3000,
                          offset_value: 6, offset_unit: :months, offset_direction: :before, anchor: :event_date)
    create(:payment_term, payable: supplier, description: "Second", amount_type: :fixed, amount_value: 2000,
                          due_date: Date.new(2026, 11, 1))

    open_contract_sheet(supplier)

    within("#payment-terms-list-supplier-#{supplier.id}") do
      expect(page.text).to match(/Reservation.*Second.*Balance/m)
    end

    close_contract_sheet
    visit event_supplier_path(supplier)

    within("#event-supplier-show-content-#{supplier.id}") do
      expect(page.text).to match(/Reservation.*Second.*Balance/m)
    end
  end

  it "edits a persisted payment term through the modal" do
    supplier = create(:event_supplier, :booked, event: event, name: "Catering Co", actual_cost: 5000)
    term = create(:payment_term, payable: supplier, description: "Deposit",
                                 amount_type: :fixed, amount_value: 2000,
                                 offset_value: 1, offset_unit: :months, offset_direction: :before, anchor: :event_date)

    open_contract_sheet(supplier)
    within("#payment-terms-list-supplier-#{supplier.id}") do
      find("button[aria-label='Edit payment term']").click
    end
    within("form#payment-term-form-#{term.id}") do
      find("input[name*='[description]']").set("Deposit (revised)")
      find("input[name*='[amount_value]']").set("2500")
      click_button "Save Payment Term"
    end

    expect(page).to have_css("#payment-terms-list-supplier-#{supplier.id}", text: "Deposit (revised)")
    expect(term.reload.description).to eq("Deposit (revised)")
    expect(term.amount_value).to eq(2500)
  end

  it "deletes a persisted payment term" do
    supplier = create(:event_supplier, :booked, event: event, name: "Photo Co", actual_cost: 4000)
    create(:payment_term, payable: supplier, description: "Deposit",
                          amount_type: :fixed, amount_value: 2000,
                          offset_value: 1, offset_unit: :months, offset_direction: :before, anchor: :event_date)

    open_contract_sheet(supplier)
    within("#payment-terms-list-supplier-#{supplier.id}") do
      find("button[aria-label='Delete payment term']").click
    end
    within("[role='alertdialog']") { click_button "Delete" }

    expect(page).to have_css("#payment-terms-list-supplier-#{supplier.id}", text: "No payment terms yet.")
    expect(supplier.reload.payment_terms).to be_empty
  end

  it "saves a custom due date via the calendar field" do
    supplier = create(:event_supplier, :booked, event: event, name: "Venue Stylist", actual_cost: 3000)
    open_contract_sheet(supplier)
    within("#payment-terms-list-supplier-#{supplier.id}") { click_button "Add Payment Term" }

    within("form#payment-term-form-new-supplier-#{supplier.id}") do
      find("input[name*='[description]']").set("Custom")
      find("input[name*='[amount_value]']").set("1000")
      check("#{'payment-term-form-new-supplier-'}#{supplier.id}_override_due_date")
      fill_in("payment-term-form-new-supplier-#{supplier.id}_due_date", with: Date.new(2026, 10, 15))
      click_button "Add Payment Term"
    end

    expect(page).to have_css("#payment-terms-list-supplier-#{supplier.id}", text: "Custom")
    term = supplier.reload.payment_terms.find_by(description: "Custom")
    expect(term.due_date_overridden?).to be(true)
    expect(term.due_date).to eq(Date.new(2026, 10, 15))
  end

  it "keeps the modal open and shows an error on invalid input" do
    supplier = create(:event_supplier, :booked, event: event, name: "Sound Co", actual_cost: 4000)
    open_contract_sheet(supplier)
    within("#payment-terms-list-supplier-#{supplier.id}") { click_button "Add Payment Term" }

    within("form#payment-term-form-new-supplier-#{supplier.id}") do
      find("input[name*='[description]']").set("Bad term")
      find("input[name*='[amount_value]']").set("0")
      click_button "Add Payment Term"
    end

    # Modal stays open with a re-rendered form carrying the validation error.
    expect(page).to have_css("form#payment-term-form-new-supplier-#{supplier.id}")
    expect(page).to have_text("must be greater than 0")
    expect(supplier.reload.payment_terms).to be_empty
  end

  it "toggles the percentage field and computes amount from actual cost" do
    supplier = create(:event_supplier, :booked, event: event, name: "Decor Co", actual_cost: 4000)
    open_contract_sheet(supplier)
    within("#payment-terms-list-supplier-#{supplier.id}") { click_button "Add Payment Term" }

    within("form#payment-term-form-new-supplier-#{supplier.id}") do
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

  it "keeps the list current when the show page sheet is closed and reopened" do
    supplier = create(:event_supplier, :booked, event: event, name: "Lights Co", actual_cost: 6000)
    list_id  = "#payment-terms-list-supplier-#{supplier.id}"

    visit event_supplier_path(supplier)
    open_contract_sheet_from_show

    within(list_id) { click_button "Add Payment Term" }
    within("form#payment-term-form-new-supplier-#{supplier.id}") do
      find("input[name*='[description]']").set("Reservation")
      find("input[name*='[amount_value]']").set("3000")
      click_button "Add Payment Term"
    end
    within(list_id) { expect(page).to have_text("Reservation") }

    close_contract_sheet
    open_contract_sheet_from_show
    within(list_id) { expect(page).to have_text("Reservation") }

    within(list_id) { find("button[aria-label='Delete payment term']").click }
    within("[role='alertdialog']") { click_button "Delete" }
    within(list_id) { expect(page).to have_text("No payment terms yet.") }

    close_contract_sheet
    open_contract_sheet_from_show
    within(list_id) { expect(page).to have_text("No payment terms yet.") }
  end
end
