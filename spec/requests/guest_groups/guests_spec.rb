require "rails_helper"

RSpec.describe "Guest group guests", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account) }
  let!(:event) { create(:event, account: account) }
  let!(:guest_group) { create(:guest_group, event: event, name: "Santos Family") }
  let(:turbo_stream_headers) { { "Accept" => "text/vnd.turbo-stream.html" } }

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "GET /guest_groups/:guest_group_id/guests" do
    let(:frame_headers) { { "Turbo-Frame" => Views::GuestGroups::AddGuestPanel.results_dom_id(guest_group) } }

    def result_ids
      Nokogiri::HTML(response.body)
        .css("##{Views::GuestGroups::AddGuestPanel.results_dom_id(guest_group)} li[id]")
        .map { |node| node["id"] }
    end

    it "lists matching guests outside the group" do
      outside = create(:guest, event: event, first_name: "Ana", last_name: "Reyes")
      other_group_guest = create(:guest, event: event, first_name: "Anabel", last_name: "Cruz", guest_group: create(:guest_group, event: event, name: "Cruz Family"))
      member = create(:guest, event: event, first_name: "Anita", last_name: "Santos", guest_group: guest_group)
      create(:guest, event: event, first_name: "Bea", last_name: "Lim")

      get guest_group_guests_path(guest_group, q: "ana"), headers: frame_headers

      expect(result_ids).to contain_exactly(
        Views::GuestGroups::GuestSearchResults.row_dom_id(outside),
        Views::GuestGroups::GuestSearchResults.row_dom_id(other_group_guest)
      )
      expect(result_ids).not_to include(Views::GuestGroups::GuestSearchResults.row_dom_id(member))
      expect(response.body).to include("In Cruz Family")
    end

    it "does not list guests from another event" do
      other_event_guest = create(:guest, event: create(:event, account: account), first_name: "Ana", last_name: "Reyes")

      get guest_group_guests_path(guest_group, q: "ana"), headers: frame_headers

      expect(result_ids).not_to include(Views::GuestGroups::GuestSearchResults.row_dom_id(other_event_guest))
    end

    it "prefills the new guest form with the group" do
      get guest_group_guests_path(guest_group), headers: { "Turbo-Frame" => Views::GuestGroups::AddGuestPanel.frame_id(guest_group) }

      input = Nokogiri::HTML(response.body).at_css("form##{Views::Guests::Form.dom_id(Guest.new)} input[name='guest[guest_group_id]']")
      expect(input["value"]).to eq(guest_group.id.to_s)
    end
  end

  describe "PATCH /guest_groups/:guest_group_id/guests/:id" do
    let!(:guest) { create(:guest, event: event, first_name: "Ana", last_name: "Reyes") }

    it "moves the guest into the group and refreshes the list with a toast" do
      patch guest_group_guest_path(guest_group, guest), headers: turbo_stream_headers

      expect(guest.reload.guest_group).to eq(guest_group)
      expect(response.body).to include(%(action="refresh"))
      expect(flash[:notice]).to eq("Ana Reyes added to Santos Family.")
    end

    it "moves a guest out of another group" do
      guest.update!(guest_group: create(:guest_group, event: event))

      patch guest_group_guest_path(guest_group, guest), headers: turbo_stream_headers

      expect(guest.reload.guest_group).to eq(guest_group)
    end

    it "returns not found for a guest from another event" do
      other_event_guest = create(:guest, event: create(:event, account: account))

      patch guest_group_guest_path(guest_group, other_event_guest), headers: turbo_stream_headers

      expect(response).to have_http_status(:not_found)
      expect(other_event_guest.reload.guest_group).to be_nil
    end

    it "returns not found for a group from another event" do
      other_group = create(:guest_group, event: create(:event, account: account))

      patch guest_group_guest_path(other_group, guest), headers: turbo_stream_headers

      expect(response).to have_http_status(:not_found)
      expect(guest.reload.guest_group).to be_nil
    end
  end
end
