require "rails_helper"

RSpec.describe "BudgetItems", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user)     { create(:user) }
  let!(:account) { create(:account).tap { |record| record.account_users.create!(user: user) } }
  let!(:event)   { create(:event, account: account) }
  let(:turbo_stream_headers) { { "Accept" => "text/vnd.turbo-stream.html" } }

  before do
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "POST /budget_items" do
    it "creates a venue role line from the composite subject param" do
      expect {
        post budget_items_path, params: { budget_item: { subject: "venue_role:ceremony", allocated_cost: "100000" } }
      }.to change(BudgetItem, :count).by(1)

      budget_item = BudgetItem.last
      expect(budget_item.venue_role).to eq("ceremony")
      expect(budget_item.supplier_category_id).to be_nil
      expect(budget_item.allocated_cost).to eq(100_000)
    end

    it "creates a supplier category line from the composite subject param" do
      supplier_category = create(:supplier_category, event: event)

      post budget_items_path, params: {
        budget_item: { subject: "supplier_category:#{supplier_category.id}", allocated_cost: "80000" }
      }

      budget_item = BudgetItem.last
      expect(budget_item.supplier_category).to eq(supplier_category)
      expect(budget_item.venue_role).to be_nil
    end

    it "rejects a blank allocated cost without raising" do
      post budget_items_path,
        params: { budget_item: { subject: "venue_role:ceremony", allocated_cost: "" } },
        headers: turbo_stream_headers

      expect(response).to have_http_status(:unprocessable_content)
      expect(BudgetItem.count).to be_zero
    end

    it "rejects an unknown venue role instead of raising" do
      post budget_items_path,
        params: { budget_item: { subject: "venue_role:banquet", allocated_cost: "1000" } },
        headers: turbo_stream_headers

      expect(response).to have_http_status(:unprocessable_content)
      expect(BudgetItem.count).to be_zero
    end

    it "rejects a supplier category belonging to another event" do
      post budget_items_path,
        params: { budget_item: { subject: "supplier_category:#{create(:supplier_category).id}", allocated_cost: "1000" } },
        headers: turbo_stream_headers

      expect(response).to have_http_status(:unprocessable_content)
      expect(BudgetItem.count).to be_zero
    end
  end

  describe "PATCH /budget_items/:id" do
    let!(:budget_item) { create(:budget_item, event: event, venue_role: :ceremony, allocated_cost: 100_000) }

    it "updates the allocated cost" do
      patch budget_item_path(budget_item), params: { budget_item: { allocated_cost: "125000" } }

      expect(budget_item.reload.allocated_cost).to eq(125_000)
    end

    it "leaves the subject untouched" do
      patch budget_item_path(budget_item),
        params: { budget_item: { allocated_cost: "1000", venue_role: "reception" } }

      expect(budget_item.reload.venue_role).to eq("ceremony")
    end

    it "does not reach a budget line from another event" do
      other = create(:budget_item, venue_role: :ceremony, allocated_cost: 10_000)

      patch budget_item_path(other), params: { budget_item: { allocated_cost: "999" } }

      expect(response).to redirect_to(budget_plan_path(status: "booked"))
      expect(other.reload.allocated_cost).to eq(10_000)
    end
  end

  describe "preserving the status filter across mutations" do
    it "keeps the active filter when a budget line is created" do
      create(:event_venue, event: event, role: :ceremony, actual_cost: 90_000)

      post budget_items_path,
        params: { status: "all", budget_item: { subject: "venue_role:ceremony", allocated_cost: "100000" } },
        headers: turbo_stream_headers

      expect(response.body).to include("₱90,000.00")
    end

    it "redirects back to the filtered page on the html path" do
      post budget_items_path,
        params: { status: "all", budget_item: { subject: "venue_role:ceremony", allocated_cost: "100000" } }

      expect(response).to redirect_to(budget_plan_path(status: "all"))
    end
  end

  describe "DELETE /budget_items/:id" do
    it "deletes the budget line" do
      budget_item = create(:budget_item, event: event, venue_role: :ceremony)

      expect { delete budget_item_path(budget_item) }.to change(BudgetItem, :count).by(-1)
    end

    it "does not reach a budget line from another event" do
      other = create(:budget_item, venue_role: :ceremony)

      expect { delete budget_item_path(other) }.not_to change(BudgetItem, :count)
    end
  end
end
