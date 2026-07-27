require 'rails_helper'

RSpec.describe "Checklists", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account) }
  let!(:event) { create(:event, account: account) }
  # Event auto-creates Checklist::DEFAULT_CHECKLISTS via after_create callback
  let(:checklist) { event.checklists.find_by!(name: "Things to bring on the wedding day") }

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  def count_queries
    count = 0
    subscription = ActiveSupport::Notifications.subscribe("sql.active_record") do |_, _, _, _, payload|
      count += 1 unless payload[:name] == "SCHEMA" || payload[:sql].start_with?("BEGIN", "COMMIT")
    end
    yield
    count
  ensure
    ActiveSupport::Notifications.unsubscribe(subscription)
  end

  describe "GET /checklists" do
    it "returns http success" do
      get checklists_path
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /checklists/:id" do
    it "renders the checklist detail" do
      get checklist_path(checklist)
      expect(response).to have_http_status(:success)
    end

    it "renders a populated checklist with groups, due dates and assignees" do
      group = create(:checklist_group, checklist: checklist, name: "Documents")
      create(:checklist_item, checklist: checklist, checklist_group: group,
                              content: "Marriage license", due_date: Date.new(2026, 8, 1), assigned_to: "Groom", done: true)
      create(:checklist_item, checklist: checklist, content: "Ungrouped task")

      get checklist_path(checklist)
      expect(response).to have_http_status(:success)
      expect(response.body).to include("Documents")
      expect(response.body).to include("Marriage license")
      expect(response.body).to include("Aug 1, 2026")
    end

    # The body is re-rendered on every drag-and-drop reorder.
    it "issues the same number of queries regardless of item count" do
      group = create(:checklist_group, checklist: checklist)
      2.times { create(:checklist_item, checklist: checklist, checklist_group: group) }
      2.times { create(:checklist_item, checklist: checklist) }
      few = count_queries { get checklist_path(checklist) }

      6.times { create(:checklist_item, checklist: checklist, checklist_group: group) }
      6.times { create(:checklist_item, checklist: checklist) }
      many = count_queries { get checklist_path(checklist) }

      expect(many).to eq(few)
    end
  end

  describe "POST /checklists" do
    it "creates a checklist scoped to the event" do
      expect {
        post checklists_path, params: { checklist: { name: "Vendor payments" } }
      }.to change { event.checklists.count }.by(1)
      expect(response).to redirect_to(checklists_path)
    end

    it "redirects on missing name" do
      post checklists_path, params: { checklist: { name: "" } }
      expect(response).to redirect_to(checklists_path)
    end
  end

  describe "PATCH /checklists/:id" do
    it "updates the checklist" do
      patch checklist_path(checklist), params: { checklist: { name: "Renamed" } }
      expect(response).to redirect_to(checklists_path)
      expect(checklist.reload.name).to eq("Renamed")
    end
  end

  describe "DELETE /checklists/:id" do
    it "destroys the checklist" do
      checklist
      expect {
        delete checklist_path(checklist)
      }.to change { event.checklists.count }.by(-1)
      expect(response).to redirect_to(checklists_path)
    end
  end

  describe "scoping to the current event" do
    let(:other_event) { create(:event, account: create(:account)) }
    let(:other_checklist) { other_event.checklists.first }

    it "cannot update a checklist belonging to another event" do
      patch checklist_path(other_checklist), params: { checklist: { name: "Hijacked" } }
      expect(response).to redirect_to(checklists_path)
      expect(other_checklist.reload.name).not_to eq("Hijacked")
    end
  end

  describe "authentication" do
    before { sign_out user }

    it "redirects unauthenticated requests to sign in" do
      get checklists_path
      expect(response).to redirect_to(new_user_session_path)
    end
  end
end
