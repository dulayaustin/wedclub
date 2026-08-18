require 'rails_helper'

RSpec.describe "ChecklistGroups", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account) }
  let!(:event) { create(:event, account: account) }
  let(:checklist) { event.checklists.first }
  let(:group) { create(:checklist_group, checklist: checklist) }

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "POST /checklists/:checklist_id/checklist_groups" do
    it "creates a group under the checklist" do
      expect {
        post checklist_checklist_groups_path(checklist), params: { checklist_group: { name: "Documents" } }
      }.to change { checklist.checklist_groups.count }.by(1)
      expect(response).to redirect_to(checklist_path(checklist))
    end

    it "redirects on missing name" do
      post checklist_checklist_groups_path(checklist), params: { checklist_group: { name: "" } }
      expect(response).to redirect_to(checklist_path(checklist))
    end

    it "offers the new group in the Add Item panel's group dropdown" do
      post checklist_checklist_groups_path(checklist),
           params: { checklist_group: { name: "Documents" } }, as: :turbo_stream

      frame_id = Views::ChecklistItems::Form.frame_id(checklist: checklist, checklist_item: ChecklistItem.new)
      get new_checklist_checklist_item_path(checklist), headers: { "Turbo-Frame" => frame_id }

      expect(response.body).to include(%(<turbo-frame id="#{frame_id}">))
      expect(response.body).to include("Documents")
    end
  end

  describe "PATCH /checklist_groups/:id" do
    it "updates the group" do
      patch checklist_group_path(group), params: { checklist_group: { name: "Renamed" } }
      expect(response).to redirect_to(checklist_path(checklist))
      expect(group.reload.name).to eq("Renamed")
    end
  end

  describe "DELETE /checklist_groups/:id" do
    it "destroys the group but keeps its items (nullified)" do
      item = create(:checklist_item, checklist: checklist, checklist_group: group)
      expect {
        delete checklist_group_path(group)
      }.to change { checklist.checklist_groups.count }.by(-1)
      expect(item.reload.checklist_group_id).to be_nil
      expect(response).to redirect_to(checklist_path(checklist))
    end
  end

  describe "scoping to the current event" do
    let(:other_group) { create(:checklist_group) }

    it "cannot update a group from another event" do
      patch checklist_group_path(other_group), params: { checklist_group: { name: "Hijacked" } }
      expect(response).to redirect_to(checklists_path)
      expect(other_group.reload.name).not_to eq("Hijacked")
    end
  end
end
