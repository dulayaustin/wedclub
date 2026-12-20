require "rails_helper"

RSpec.describe "Guest group leaders", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account) }
  let!(:event) { create(:event, account: account) }
  let!(:guest_group) { create(:guest_group, event: event, name: "Santos Family") }
  let!(:member) { create(:guest, event: event, guest_group: guest_group) }
  let(:turbo_stream_headers) { { "Accept" => "text/vnd.turbo-stream.html" } }

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "GET /guest_groups/:guest_group_id/leader/edit" do
    let(:frame_headers) { { "Turbo-Frame" => Views::GuestGroups::LeaderForm.frame_id(guest_group) } }

    def option_values
      Nokogiri::HTML(response.body).css("[data-value]").map { |node| node["data-value"] }
    end

    it "offers only the group's members" do
      outsider = create(:guest, event: event)

      get edit_guest_group_leader_path(guest_group), headers: frame_headers

      expect(response).to have_http_status(:ok)
      expect(option_values).to include(member.id.to_s)
      expect(option_values).not_to include(outsider.id.to_s)
    end
  end

  describe "PATCH /guest_groups/:guest_group_id/leader" do
    it "assigns a member as leader and toasts" do
      patch guest_group_leader_path(guest_group), params: { guest_group: { leader_id: member.id } }, headers: turbo_stream_headers

      expect(response).to have_http_status(:ok)
      expect(guest_group.reload.leader).to eq(member)
      expect(response.body).to include('action="toast"')
    end

    it "moves the leader marker from the previous leader to the new one" do
      previous_leader = create(:guest, event: event, guest_group: guest_group)
      guest_group.update!(leader: previous_leader)

      patch guest_group_leader_path(guest_group), params: { guest_group: { leader_id: member.id } }, headers: turbo_stream_headers

      document = Nokogiri::HTML(response.body)
      new_marker = document.at_css("turbo-stream[target='#{Views::Guests::LeaderMarker.dom_id(member)}'] template")
      previous_marker = document.at_css("turbo-stream[target='#{Views::Guests::LeaderMarker.dom_id(previous_leader)}'] template")
      expect(new_marker.inner_html).to include("Group leader")
      expect(previous_marker.inner_html).not_to include("Group leader")
    end

    it "removes the leader when blank" do
      guest_group.update!(leader: member)

      patch guest_group_leader_path(guest_group), params: { guest_group: { leader_id: "" } }, headers: turbo_stream_headers

      expect(guest_group.reload.leader).to be_nil
    end

    it "rejects a guest outside the group" do
      outsider = create(:guest, event: event)

      patch guest_group_leader_path(guest_group), params: { guest_group: { leader_id: outsider.id } }, headers: turbo_stream_headers

      expect(response).to have_http_status(:unprocessable_content)
      expect(guest_group.reload.leader).to be_nil
    end

    it "does not reach another event's group" do
      other_group = create(:guest_group)

      patch guest_group_leader_path(other_group), params: { guest_group: { leader_id: "" } }, headers: turbo_stream_headers

      expect(response).to have_http_status(:not_found)
    end
  end
end
