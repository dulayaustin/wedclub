require "rails_helper"

RSpec.describe "Payments", type: :system, js: true do
  let(:user)    { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)  { create(:event, account: account, event_date: Date.new(2026, 12, 1)) }

  before do
    sign_in_as(user)
    select_account(account)
  end

  # Drives the custom RubyUI Select for the payment_method field (required).
  # Scope the call inside the relevant form with `within`.
  def choose_payment_method(value = "cash")
    find("[role='combobox']").click
    find("[role='option'][data-value='#{value}']").click
  end

  describe "setting up payment terms after booking" do
    let!(:supplier) { create(:event_supplier, :booked, event: event, name: "Fresh Florals", actual_cost: 10_000) }

    it "guides the planner from an empty payments area to recording against a term" do
      visit event_supplier_path(supplier)

      within("#event-supplier-show-content-#{supplier.id}") do
        expect(page).to have_text("Set up payment terms")
        expect(page).to have_no_button("Record Payment")
        click_button "Add Payment Terms"
      end

      expect(page).to have_css("h3", text: "Payment Terms")
      within("#payment-terms-list-supplier-#{supplier.id}") { click_button "Add Payment Term" }
      within("form#payment-term-form-new-supplier-#{supplier.id}") do
        find("input[name*='[description]']").set("Downpayment")
        find("input[name*='[amount_value]']").set("4000")
        click_button "Add Payment Term"
      end
      expect(page).to have_css("#payment-terms-list-supplier-#{supplier.id}", text: "Downpayment")

      find("button[data-action*='ruby-ui--sheet-content#close']").click
      expect(page).to have_no_css("[data-controller~='ruby-ui--sheet-content']")

      term = supplier.payment_terms.find_by!(description: "Downpayment")
      within("#event-supplier-show-content-#{supplier.id}") do
        expect(page).to have_no_text("Set up payment terms")
        expect(page).to have_css("#payment-terms-unscheduled-supplier-#{supplier.id}", text: "₱6,000.00 isn't scheduled yet")
        expect(page).to have_css("#payment-term-#{term.id}", text: "Downpayment")
        within("#payment-term-#{term.id}") { expect(page).to have_button("Record Payment") }
      end
    end
  end

  describe "recording a payment against a single term" do
    let!(:supplier) { create(:event_supplier, :booked, event: event, name: "Solo Florals", actual_cost: 5_000) }
    let!(:term) { create(:payment_term, :fixed, payable: supplier, description: "Full payment", amount_value: 5_000) }

    it "creates a payment and updates the running total" do
      visit event_supplier_path(supplier)

      within("#payment-term-#{term.id}") do
        click_button "Record Payment"
      end

      within("form#remittance-add-form-term-#{term.id}") do
        find("#remittance_add_form_term_#{term.id}_amount").set("2000")
        choose_payment_method("cash")
        click_button "Record Payment"
      end

      expect(page).to have_text("Paid ₱2,000.00 of ₱5,000.00")
      expect(page).to have_css("[role='status'], span, div", text: "Partial")
      expect(supplier.reload.remittances.size).to eq(1)
      payment = supplier.remittances.first
      expect(payment.amount).to eq(2_000)
      expect(payment.payment_method).to eq("cash")
      expect(payment.payment_term).to eq(term)
    end

    it "renders multi-line notes in full, preserving the line breaks" do
      long_line = "Coordinate with the venue coordinator about the final setup time before the ceremony."
      notes     = "Deposit received in cash.\nBalance due on delivery.\n#{long_line}"

      visit event_supplier_path(supplier)

      within("#payment-term-#{term.id}") do
        click_button "Record Payment"
      end

      within("form#remittance-add-form-term-#{term.id}") do
        find("#remittance_add_form_term_#{term.id}_amount").set("2000")
        choose_payment_method("cash")
        find("#remittance_add_form_term_#{term.id}_notes").set(notes)
        click_button "Record Payment"
      end

      expect(page).to have_text("Paid ₱2,000.00 of ₱5,000.00")
      payment = supplier.reload.remittances.first

      row = find("#remittance-row-#{payment.id}")
      expect(row.text).to include("Deposit received in cash.\nBalance due on delivery.")
      expect(row.text).to include(long_line)
    end

    it "uploads a receipt, closes the dialog, and links the stored file" do
      visit event_supplier_path(supplier)

      within("#payment-term-#{term.id}") do
        click_button "Record Payment"
      end

      within("form#remittance-add-form-term-#{term.id}") do
        find("#remittance_add_form_term_#{term.id}_amount").set("2000")
        choose_payment_method("cash")
        attach_file("remittance_add_form_term_#{term.id}_receipt", browser_readable_fixture("receipt.png"))
        click_button "Record Payment"
      end

      expect(page).to have_text("Paid ₱2,000.00 of ₱5,000.00")
      expect(page).to have_no_css("form#remittance-add-form-term-#{term.id}")

      payment = supplier.reload.remittances.first
      expect(payment.receipt).to be_attached
      expect(payment.receipt.filename.to_s).to eq("receipt.png")
      expect(page).to have_button("receipt.png")
    end

    it "previews a stored receipt in a dialog with a download option" do
      payment = create(:remittance, payable: supplier, amount: 2_000)
      payment.receipt.attach(io: file_fixture("receipt.png").open, filename: "receipt.png", content_type: "image/png")

      visit event_supplier_path(supplier)

      within("#remittance-row-#{payment.id}") { click_button "receipt.png" }

      expect(page).to have_css("img[src*='#{payment.receipt.filename}']")
      expect(page).to have_link("Download")
    end

    it "keeps the dialog open and restores the submit button when the receipt is rejected" do
      visit event_supplier_path(supplier)

      within("#payment-term-#{term.id}") do
        click_button "Record Payment"
      end

      within("form#remittance-add-form-term-#{term.id}") do
        find("#remittance_add_form_term_#{term.id}_amount").set("2000")
        choose_payment_method("cash")
        attach_file("remittance_add_form_term_#{term.id}_receipt", browser_readable_fixture("receipt.txt"))
        click_button "Record Payment"
      end

      expect(page).to have_text("must be an image or PDF")
      expect(page).to have_button("Record Payment", disabled: false)
      expect(supplier.reload.remittances).to be_empty
    end
  end

  describe "recording a payment against a specific term" do
    let!(:supplier) { create(:event_supplier, :booked, event: event, name: "Tiered Florals", actual_cost: 10_000) }
    let!(:term) do
      create(:payment_term, payable: supplier, description: "Reservation",
                            amount_type: :percentage, amount_value: 5000, percentage: 50,
                            offset_value: 6, offset_unit: :months, offset_direction: :before, anchor: :event_date)
    end

    it "flips the term to Partial, then Paid" do
      visit event_supplier_path(supplier)

      within("#payment-term-#{term.id}") do
        click_button "Record Payment"
      end

      within("form#remittance-add-form-term-#{term.id}") do
        find("#remittance_add_form_term_#{term.id}_amount").set("3000")
        choose_payment_method("cash")
        click_button "Record Payment"
      end

      within("#payment-term-#{term.id}") do
        expect(page).to have_text("Partial")
        expect(page).to have_text("₱3,000.00 / ₱5,000.00")
      end

      within("#payment-term-#{term.id}") do
        click_button "Record Payment"
      end
      within("form#remittance-add-form-term-#{term.id}") do
        find("#remittance_add_form_term_#{term.id}_amount").set("2000")
        choose_payment_method("cash")
        click_button "Record Payment"
      end

      within("#payment-term-#{term.id}") do
        expect(page).to have_text("Paid")
        expect(page).to have_text("₱5,000.00 / ₱5,000.00")
        # Fully paid: the per-term Record Payment button is hidden.
        expect(page).not_to have_button("Record Payment")
      end

      expect(supplier.reload.paid_amount).to eq(5_000)
      expect(term.reload.payment_status).to eq(:paid)
    end
  end

  describe "editing a payment" do
    let!(:supplier) { create(:event_supplier, :booked, event: event, name: "Edit Florals", actual_cost: 5_000) }
    let!(:payment) do
      create(:remittance, :with_term, payable: supplier, amount: 1_000, paid_at: Date.current,
                                      payment_method: :cash, reference: "OLD-REF")
    end

    it "disables the amount field and updates other fields" do
      visit event_supplier_path(supplier)

      within("#remittance-row-#{payment.id}") do
        find("button[aria-label='Edit']").click
      end

      within("form#remittance-edit-form-#{payment.id}") do
        expect(page).to have_field("remittance_edit_form_#{payment.id}_amount", disabled: true)
        fill_in "remittance_edit_form_#{payment.id}_reference", with: "NEW-REF"
        click_button "Update Payment"
      end

      expect(page).to have_text("NEW-REF")
      payment.reload
      expect(payment.amount).to eq(1_000)
      expect(payment.reference).to eq("NEW-REF")
    end
  end

  describe "deleting a payment" do
    let!(:supplier) { create(:event_supplier, :booked, event: event, name: "Refund Florals", actual_cost: 5_000) }
    let!(:payment) { create(:remittance, :with_term, payable: supplier, amount: 1_000, paid_at: Date.current) }

    it "removes the payment and reverts the status" do
      visit event_supplier_path(supplier)

      within("#remittance-row-#{payment.id}") do
        click_button "Delete"
      end
      find("[role='alertdialog'] button", text: "Delete").trigger("click")

      expect(page).not_to have_css("#remittance-row-#{payment.id}")
      expect(page).to have_text("Paid ₱0.00 of ₱5,000.00")
      expect(supplier.reload.remittances.count).to eq(0)
    end
  end

  describe "recording a payment against an EventVenue" do
    let!(:event_venue) { create(:event_venue, :booked, event: event, name: "Hall A", role: :reception, actual_cost: 8_000) }
    let!(:term) { create(:payment_term, :fixed, payable: event_venue, description: "Venue deposit", amount_value: 8_000) }

    it "creates a payment against the venue" do
      visit event_venue_path(event_venue)

      within("#payment-term-#{term.id}") do
        click_button "Record Payment"
      end

      within("form#remittance-add-form-term-#{term.id}") do
        find("#remittance_add_form_term_#{term.id}_amount").set("3500")
        choose_payment_method("cash")
        click_button "Record Payment"
      end

      expect(page).to have_text("Paid ₱3,500.00 of ₱8,000.00")
      expect(event_venue.reload.remittances.size).to eq(1)
    end
  end
end
