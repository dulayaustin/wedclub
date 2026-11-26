require "rails_helper"

RSpec.describe "Payments", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user)     { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)   { create(:event, account: account) }
  let!(:supplier) { create(:event_supplier, event: event, name: "Bloom Florists", actual_cost: 20_000) }

  before do
    sign_in user
    # Sets both account and event session (AccountSessionsController picks account.events.first)
    post account_session_path, params: { account_id: account.id }
  end

  describe "POST /payment_terms/:payment_term_id/remittances" do
    let!(:payment_term) { create(:payment_term, :fixed, payable: supplier, amount_value: 5_000) }

    it "records a payment against the term" do
      expect do
        post payment_term_remittances_path(payment_term), params: {
          remittance: { amount: "2000", paid_at: Date.current.to_s, payment_method: "cash" }
        }
      end.to change(payment_term.remittances, :count).by(1)

      payment = payment_term.remittances.order(:created_at).last
      expect(payment.payable).to eq(supplier)
      expect(payment.amount).to eq(2_000)
      expect(payment.payment_method).to eq("cash")
    end

    it "rejects a payment without a payment_method" do
      expect do
        post payment_term_remittances_path(payment_term),
             params: { remittance: { amount: "2000", paid_at: Date.current.to_s } },
             headers: { "Accept" => "text/vnd.turbo-stream.html" }
      end.not_to change(Remittance, :count)

      expect(response).to have_http_status(422)
    end

    it "refuses a payment term from another event" do
      other_term = create(:payment_term, :fixed, payable: create(:event_supplier, actual_cost: 1_000))

      expect do
        post payment_term_remittances_path(other_term), params: {
          remittance: { amount: "500", paid_at: Date.current.to_s, payment_method: "cash" }
        }
      end.not_to change(Remittance, :count)

      expect(response).to redirect_to(event_path(event))
    end
  end

  describe "POST /event_suppliers/:event_supplier_id/remittances" do
    it "is not routable, so every payment belongs to a payment term" do
      expect do
        Rails.application.routes.recognize_path("/event_suppliers/#{supplier.id}/remittances", method: :post)
      end.to raise_error(ActionController::RoutingError)
    end
  end

  describe "GET /event_suppliers/:id — booked without payment terms" do
    let!(:booked_supplier) { create(:event_supplier, :booked, event: event, actual_cost: 10_000) }

    it "prompts to set up payment terms instead of offering Record Payment" do
      get event_supplier_path(booked_supplier)

      document = Nokogiri::HTML(response.body)
      expect(document.at_css("#payment-terms-setup-supplier-#{booked_supplier.id}")).to be_present
      expect(document.css("button").map { |button| button.text.strip }).not_to include("Record Payment")
      expect(response.body).to include(%(src="#{event_supplier_payment_terms_path(booked_supplier)}"))
    end
  end

  describe "GET /event_suppliers/:id — terms short of the actual cost" do
    let!(:booked_supplier) { create(:event_supplier, :booked, event: event, actual_cost: 10_000) }

    it "warns about the unscheduled amount until the terms cover the cost" do
      create(:payment_term, :fixed, payable: booked_supplier, amount_value: 4_000)
      get event_supplier_path(booked_supplier)
      expect(response.body).to include("payment-terms-unscheduled-supplier-#{booked_supplier.id}")

      create(:payment_term, :fixed, payable: booked_supplier, amount_value: 6_000)
      get event_supplier_path(booked_supplier)
      expect(response.body).not_to include("payment-terms-unscheduled-supplier-#{booked_supplier.id}")
    end
  end

  describe "PATCH /payments/:id" do
    let!(:payment) do
      create(:remittance, payable: supplier, amount: 2_000, paid_at: Date.current,
                       payment_method: :cash, reference: "OLD-REF")
    end

    it "updates other fields but never changes the amount" do
      patch remittance_path(payment), params: {
        remittance: { amount: "9999", reference: "NEW-REF" }
      }

      payment.reload
      expect(payment.amount).to eq(2_000)
      expect(payment.reference).to eq("NEW-REF")
    end
  end

  describe "GET /event_suppliers/:id — per-term Record Payment visibility" do
    let!(:booked_supplier) { create(:event_supplier, :booked, event: event, actual_cost: 10_000) }
    let!(:unpaid_term) do
      create(:payment_term, payable: booked_supplier, description: "Balance",
                            amount_type: :fixed, amount_value: 2_000)
    end
    let!(:paid_term) do
      create(:payment_term, payable: booked_supplier, description: "Deposit",
                            amount_type: :fixed, amount_value: 3_000)
    end

    before do
      create(:remittance, payable: booked_supplier, payment_term: paid_term,
                       amount: 3_000, paid_at: Date.current, payment_method: :cash)
    end

    it "renders the add-payment form for an unpaid term but hides it for a paid term" do
      get event_supplier_path(booked_supplier)

      expect(response.body).to include("remittance-add-form-term-#{unpaid_term.id}")
      expect(response.body).not_to include("remittance-add-form-term-#{paid_term.id}")
    end
  end
end
