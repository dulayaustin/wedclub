require "rails_helper"

RSpec.describe "FinancialReports", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user)     { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)   { create(:event, account: account) }

  before do
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "GET /financial_report" do
    it "requires authentication" do
      sign_out user
      get financial_report_path
      expect(response).to redirect_to(new_user_session_path)
    end

    it "returns http success" do
      get financial_report_path
      expect(response).to have_http_status(:success)
    end

    it "renders an empty state when the event has no payables" do
      get financial_report_path
      expect(response.body).to include("No booked or prospective venues or suppliers yet.")
    end

    context "with payables" do
      let!(:booked)    { create(:event_supplier, :booked, event: event, name: "Bloom Florists", actual_cost: 20_000) }
      let!(:cancelled) { create(:event_supplier, :cancelled, event: event, name: "Dropped Caterer") }

      before { create(:remittance, payable: booked, amount: 8_000, paid_at: Date.new(2026, 6, 12)) }

      it "lists booked payables" do
        get financial_report_path
        expect(response.body).to include("Bloom Florists")
      end

      it "omits cancelled payables" do
        get financial_report_path
        expect(response.body).not_to include("Dropped Caterer")
      end

      it "renders the cost, paid, and unpaid figures in the account currency" do
        get financial_report_path
        expect(response.body).to include("₱20,000.00", "₱8,000.00", "₱12,000.00")
      end

      it "renders the recorded payment inside the accordion" do
        get financial_report_path
        expect(response.body).to include("Jun 12, 2026")
      end
    end

    context "for a supplier belonging to another event" do
      let(:other_event) { create(:event, account: account) }

      before { create(:event_supplier, :booked, event: other_event, name: "Other Event Supplier") }

      it "does not leak it into the current event's report" do
        get financial_report_path
        expect(response.body).not_to include("Other Event Supplier")
      end
    end
  end
end
