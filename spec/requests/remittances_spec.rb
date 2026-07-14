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

  describe "POST /event_suppliers/:event_supplier_id/payments" do
    it "creates a payment when payment_method is present" do
      expect do
        post event_supplier_remittances_path(supplier), params: {
          remittance: { amount: "2000", paid_at: Date.current.to_s, payment_method: "cash" }
        }
      end.to change(supplier.remittances, :count).by(1)

      payment = supplier.remittances.order(:created_at).last
      expect(payment.amount).to eq(2_000)
      expect(payment.payment_method).to eq("cash")
    end

    it "rejects a payment without a payment_method" do
      expect do
        post event_supplier_remittances_path(supplier),
             params: { remittance: { amount: "2000", paid_at: Date.current.to_s } },
             headers: { "Accept" => "text/vnd.turbo-stream.html" }
      end.not_to change(Remittance, :count)

      expect(response).to have_http_status(422)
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
