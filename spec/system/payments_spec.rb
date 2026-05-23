require "rails_helper"

RSpec.describe "Payments", type: :system, js: true do
  let(:user)    { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)  { create(:event, account: account, event_date: Date.new(2026, 12, 1)) }

  before do
    sign_in_as(user)
    select_account(account)
  end

  describe "recording a payment without payment terms" do
    let!(:supplier) { create(:event_supplier, event: event, name: "Solo Florals", actual_cost: 5_000) }

    it "creates a payment and updates the running total" do
      visit event_supplier_path(supplier)

      within("#event-supplier-show-content-#{supplier.id}") do
        click_button "Record Payment"
      end

      within("form#payment-add-form-supplier-#{supplier.id}") do
        find("#payment_add_form_supplier_#{supplier.id}_amount").set("2000")
        click_button "Record Payment"
      end

      expect(page).to have_text("Paid ₱2,000.00 of ₱5,000.00")
      expect(page).to have_css("[role='status'], span, div", text: "Partial")
      expect(supplier.reload.payments.size).to eq(1)
      payment = supplier.payments.first
      expect(payment.amount).to eq(2_000)
      expect(payment.payment_term_id).to be_nil
    end
  end

  describe "recording a payment against a specific term" do
    let!(:supplier) { create(:event_supplier, event: event, name: "Tiered Florals", actual_cost: 10_000) }
    let!(:term) do
      create(:payment_term, payable: supplier, position: 0, description: "Reservation",
                            amount_type: :percentage, amount_value: 5000, percentage: 50,
                            offset_value: 6, offset_unit: :months, offset_direction: :before, anchor: :event_date)
    end

    it "flips the term to Partial, then Paid" do
      visit event_supplier_path(supplier)

      within("#payment-term-#{term.id}") do
        click_button "Record Payment"
      end

      within("form#payment-add-form-term-#{term.id}") do
        find("#payment_add_form_term_#{term.id}_amount").set("3000")
        click_button "Record Payment"
      end

      within("#payment-term-#{term.id}") do
        expect(page).to have_text("Partial")
        expect(page).to have_text("₱3,000.00 / ₱5,000.00")
      end

      within("#payment-term-#{term.id}") do
        click_button "Record Payment"
      end
      within("form#payment-add-form-term-#{term.id}") do
        find("#payment_add_form_term_#{term.id}_amount").set("2000")
        click_button "Record Payment"
      end

      within("#payment-term-#{term.id}") do
        expect(page).to have_text("Paid")
        expect(page).to have_text("₱5,000.00 / ₱5,000.00")
      end

      expect(supplier.reload.paid_amount).to eq(5_000)
      expect(term.reload.payment_status).to eq(:paid)
    end
  end

  describe "deleting a payment" do
    let!(:supplier) { create(:event_supplier, event: event, name: "Refund Florals", actual_cost: 5_000) }
    let!(:payment) { create(:payment, payable: supplier, amount: 1_000, paid_at: Date.current) }

    it "removes the payment and reverts the status" do
      visit event_supplier_path(supplier)

      within("#payment-row-#{payment.id}") do
        click_button "Delete"
      end
      find("[role='alertdialog'] button", text: "Delete").trigger("click")

      expect(page).not_to have_css("#payment-row-#{payment.id}")
      expect(page).to have_text("Paid ₱0.00 of ₱5,000.00")
      expect(supplier.reload.payments.count).to eq(0)
    end
  end

  describe "recording a payment against an EventVenue" do
    let!(:venue)       { create(:venue, name: "Hall A") }
    let!(:event_venue) { create(:event_venue, event: event, venue: venue, role: :reception, actual_cost: 8_000) }

    it "creates a payment against the venue" do
      visit event_venue_path(event_venue)

      within("#event-venue-show-content-#{event_venue.id}") do
        click_button "Record Payment"
      end

      within("form#payment-add-form-venue-#{event_venue.id}") do
        find("#payment_add_form_venue_#{event_venue.id}_amount").set("3500")
        click_button "Record Payment"
      end

      expect(page).to have_text("Paid ₱3,500.00 of ₱8,000.00")
      expect(event_venue.reload.payments.size).to eq(1)
    end
  end
end
