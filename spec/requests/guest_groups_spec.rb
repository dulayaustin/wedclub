require 'rails_helper'

RSpec.describe "Guest groups", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account) }
  let!(:event) { create(:event, account: account) }
  let(:turbo_stream_headers) { { "Accept" => "text/vnd.turbo-stream.html" } }

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "POST /guest_groups" do
    it "creates the group and appends its box to the fully loaded guest table" do
      expect {
        post guest_groups_path, params: { guest_group: { name: "Santos Family" } }, headers: turbo_stream_headers
      }.to change(event.guest_groups, :count).by(1)

      guest_group = event.guest_groups.last
      stream = Nokogiri::HTML(response.body).at_css("turbo-stream[action='append'][targets]")
      expect(stream["targets"]).to eq(Views::Guests::Index.fully_loaded_table_selector)
      expect(response.body).to include(%(id="#{Views::GuestGroups::Section.body_dom_id(guest_group)}"))
      expect(response.body).to include("Santos Family")
      expect(response.body).to include(%(action="toast"))
    end

    it "gives the ungrouped list a drop target when the first group is created" do
      post guest_groups_path, params: { guest_group: { name: "Santos Family" } }, headers: turbo_stream_headers

      expect(response.body).to include(%(<turbo-stream action="append" target="#{Views::Guests::Index.table_body_dom_id}">))
    end

    it "adds no second drop target to the ungrouped list for a later group" do
      create(:guest_group, event: event)

      post guest_groups_path, params: { guest_group: { name: "Santos Family" } }, headers: turbo_stream_headers

      expect(response.body).not_to include(%(target="#{Views::Guests::Index.table_body_dom_id}"))
    end

    it "keeps the sheet open with an error when the name is blank" do
      post guest_groups_path, params: { guest_group: { name: "" } }, headers: turbo_stream_headers

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(%(target="#{Views::GuestGroups::Form.dom_id(GuestGroup.new)}"))
    end

    it "rejects a name already used in the event" do
      create(:guest_group, event: event, name: "Santos Family")

      expect {
        post guest_groups_path, params: { guest_group: { name: "Santos Family" } }, headers: turbo_stream_headers
      }.not_to change(GuestGroup, :count)
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe "PATCH /guest_groups/:id" do
    let!(:guest_group) { create(:guest_group, event: event, name: "Santos Family") }

    it "renames the group and replaces its legend" do
      patch guest_group_path(guest_group), params: { guest_group: { name: "Reyes Family" } }, headers: turbo_stream_headers

      expect(guest_group.reload.name).to eq("Reyes Family")
      expect(response.body).to include(%(<turbo-stream action="replace" target="#{Views::GuestGroups::Legend.dom_id(guest_group)}">))
      expect(response.body).to include(%(action="toast"))
    end

    it "keeps the RSVP summary in the replaced legend" do
      create_list(:guest, 2, event: event, guest_group: guest_group)

      patch guest_group_path(guest_group), params: { guest_group: { name: "Reyes Family" } }, headers: turbo_stream_headers

      expect(Nokogiri::HTML(response.body).at_css("##{Views::GuestGroups::RsvpSummary.dom_id(guest_group)}").text).to eq("0 of 2 attending")
    end

    it "does not touch a group from another event" do
      outsider_group = create(:guest_group, name: "Outsider")

      patch guest_group_path(outsider_group), params: { guest_group: { name: "Taken" } }, headers: turbo_stream_headers

      expect(response).to have_http_status(:not_found)
      expect(outsider_group.reload.name).to eq("Outsider")
    end
  end

  describe "DELETE /guest_groups/:id" do
    let!(:guest_group) { create(:guest_group, event: event) }
    let!(:guest) { create(:guest, event: event, guest_group: guest_group) }

    it "deletes the group, keeps its guests ungrouped and refreshes the list" do
      delete guest_group_path(guest_group), headers: turbo_stream_headers

      expect(GuestGroup.exists?(guest_group.id)).to be(false)
      expect(guest.reload.guest_group).to be_nil
      expect(response.body).to include(%(<turbo-stream action="refresh"))
      expect(flash[:notice]).to eq("Group deleted.")
    end
  end
end
