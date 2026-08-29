require 'rails_helper'

RSpec.describe "ChecklistItems", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account) }
  let!(:event) { create(:event, account: account) }
  let(:checklist) { event.checklists.first }
  let(:item) { create(:checklist_item, checklist: checklist) }

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "POST /checklists/:checklist_id/checklist_items" do
    it "creates an item under the checklist" do
      expect {
        post checklist_checklist_items_path(checklist), params: { checklist_item: { content: "Bring the rings" } }
      }.to change { checklist.checklist_items.count }.by(1)
      expect(response).to redirect_to(checklist_path(checklist))
    end

    it "assigns an incrementing position" do
      post checklist_checklist_items_path(checklist), params: { checklist_item: { content: "First" } }
      post checklist_checklist_items_path(checklist), params: { checklist_item: { content: "Second" } }
      expect(checklist.checklist_items.order(:position).pluck(:content)).to eq(%w[First Second])
    end

    it "redirects on missing content" do
      post checklist_checklist_items_path(checklist), params: { checklist_item: { content: "" } }
      expect(response).to redirect_to(checklist_path(checklist))
    end

    it "stores notes on the item" do
      post checklist_checklist_items_path(checklist),
           params: { checklist_item: { content: "Bring the rings", notes: "Ask the best man to hold them." } }
      expect(checklist.checklist_items.last.notes).to eq("Ask the best man to hold them.")
    end

    it "adds an item into a specific group" do
      group = create(:checklist_group, checklist: checklist)
      post checklist_checklist_items_path(checklist),
           params: { checklist_item: { content: "Grouped task", checklist_group_id: group.id } }
      expect(group.checklist_items.pluck(:content)).to eq([ "Grouped task" ])
    end

    it "re-renders the submitting group form on validation error" do
      group = create(:checklist_group, checklist: checklist)
      form_id = "checklist-item-form-group-#{group.id}"
      post checklist_checklist_items_path(checklist),
           params: { checklist_item: { content: "", checklist_group_id: group.id }, form_id: form_id },
           as: :turbo_stream
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(form_id)
      # The group is fixed for a per-group form, so the Group select is hidden.
      expect(response.body).not_to match(/Select a group|>Group</)
    end
  end

  describe "PATCH /checklist_items/:id (done-toggle)" do
    it "marks the item done" do
      patch checklist_item_path(item), params: { checklist_item: { done: "1" } }
      expect(item.reload.done).to be(true)
      expect(response).to redirect_to(checklist_path(checklist))
    end

    it "marks the item not done" do
      item.update!(done: true)
      patch checklist_item_path(item), params: { checklist_item: { done: "0" } }
      expect(item.reload.done).to be(false)
    end

    it "updates other fields" do
      patch checklist_item_path(item), params: { checklist_item: { content: "Updated", assigned_to: "Best man", notes: "Hand them over before the ceremony." } }
      expect(item.reload.content).to eq("Updated")
      expect(item.assigned_to).to eq("Best man")
      expect(item.notes).to eq("Hand them over before the ceremony.")
    end
  end

  describe "DELETE /checklist_items/:id" do
    it "destroys the item" do
      item
      expect {
        delete checklist_item_path(item)
      }.to change { checklist.checklist_items.count }.by(-1)
      expect(response).to redirect_to(checklist_path(checklist))
    end
  end

  describe "PATCH /checklists/:checklist_id/checklist_items/reorder" do
    let!(:first)  { create(:checklist_item, checklist: checklist, content: "First") }
    let!(:second) { create(:checklist_item, checklist: checklist, content: "Second") }
    let(:group) { create(:checklist_group, checklist: checklist) }

    it "persists the new order" do
      patch reorder_checklist_checklist_items_path(checklist),
            params: { checklist_group_id: "", checklist_item_ids: [ second.id, first.id ] }

      expect(checklist.checklist_items.order(:position).pluck(:content)).to eq(%w[Second First])
    end

    it "re-renders the checklist body as a turbo_stream" do
      patch reorder_checklist_checklist_items_path(checklist),
            params: { checklist_group_id: "", checklist_item_ids: [ second.id, first.id ] },
            headers: { "Accept" => "text/vnd.turbo-stream.html" }

      expect(response).to have_http_status(:success)
      expect(response.body).to include("checklist-body-#{checklist.id}")
    end

    it "moves an item into a group" do
      patch reorder_checklist_checklist_items_path(checklist),
            params: { checklist_group_id: group.id, checklist_item_ids: [ first.id ] }

      expect(first.reload.checklist_group_id).to eq(group.id)
    end

    it "responds unprocessable for a group from another checklist" do
      patch reorder_checklist_checklist_items_path(checklist),
            params: { checklist_group_id: create(:checklist_group).id, checklist_item_ids: [ first.id ] },
            headers: { "Accept" => "text/vnd.turbo-stream.html" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(first.reload.checklist_group_id).to be_nil
    end
  end

  describe "scoping to the current event" do
    let(:other_item) { create(:checklist_item) }

    it "cannot update an item from another event" do
      patch checklist_item_path(other_item), params: { checklist_item: { content: "Hijacked" } }
      expect(response).to redirect_to(checklists_path)
      expect(other_item.reload.content).not_to eq("Hijacked")
    end

    it "cannot reorder items in a checklist from another event" do
      other_checklist = create(:checklist_item).checklist

      patch reorder_checklist_checklist_items_path(other_checklist),
            params: { checklist_group_id: "", checklist_item_ids: [ other_checklist.checklist_items.first.id ] }

      expect(response).to redirect_to(checklists_path)
    end
  end
end
