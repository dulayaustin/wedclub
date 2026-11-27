require "rails_helper"

RSpec.describe "BudgetPlans", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user)     { create(:user) }
  let!(:account) { create(:account).tap { |record| record.account_users.create!(user: user) } }
  let!(:event)   { create(:event, account: account) }

  before do
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "GET /budget_plan" do
    it "renders the budget page" do
      create(:budget_item, event: event, venue_role: :ceremony, allocated_cost: 100_000)

      get budget_plan_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Ceremony venue")
    end

    it "explains how the remaining budget is calculated" do
      get budget_plan_path

      expect(response.body).to include(Views::BudgetPlans::Summary::REMAINING_EXPLANATION)
    end

    it "counts only booked spend by default" do
      create(:budget_item, event: event, venue_role: :ceremony, allocated_cost: 100_000)
      create(:event_venue, event: event, role: :ceremony, actual_cost: 90_000)

      get budget_plan_path

      expect(response.body).not_to include("₱90,000.00")
    end

    it "counts prospective spend when the filter asks for it" do
      create(:budget_item, event: event, venue_role: :ceremony, allocated_cost: 100_000)
      create(:event_venue, event: event, role: :ceremony, actual_cost: 90_000)

      get budget_plan_path(status: "all")

      expect(response.body).to include("₱90,000.00")
    end

    it "falls back to the booked filter for an unknown status" do
      create(:budget_item, event: event, venue_role: :ceremony, allocated_cost: 100_000)
      create(:event_venue, event: event, role: :ceremony, actual_cost: 90_000)

      get budget_plan_path(status: "bogus")

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("₱90,000.00")
    end
  end

  describe "PATCH /budget_plan" do
    it "sets the total budget" do
      patch budget_plan_path, params: { event: { total_budget: "750000" } }

      expect(response).to have_http_status(:redirect)
      expect(event.reload.total_budget).to eq(750_000)
    end

    it "clears the total budget when submitted blank" do
      event.update!(total_budget: 500_000)

      patch budget_plan_path, params: { event: { total_budget: "" } }

      expect(event.reload.total_budget).to be_nil
    end

    it "rejects a negative total budget" do
      patch budget_plan_path,
        params: { event: { total_budget: "-1" } },
        headers: { "Accept" => "text/vnd.turbo-stream.html" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(event.reload.total_budget).to be_nil
    end
  end
end
