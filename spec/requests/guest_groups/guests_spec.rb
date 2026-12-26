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

    it "locks the new guest form to the group" do
      get guest_group_guests_path(guest_group), headers: { "Turbo-Frame" => Views::GuestGroups::AddGuestPanel.frame_id(guest_group) }

      form = Nokogiri::HTML(response.body).at_css("form##{Views::Guests::Form.dom_id(Guest.new)}")
      group_name_input = form.at_css("#guest_group_name")
      expect(form.at_css("input[type='hidden'][name='guest[guest_group_id]']")["value"]).to eq(guest_group.id.to_s)
      expect(group_name_input["value"]).to eq("Santos Family")
      expect(group_name_input["readonly"]).not_to be_nil
    end

    it "keeps the group locked when the new guest fails to save" do
      post guests_path,
        params:  { group_locked: "true", guest: { first_name: "", last_name: "Reyes", guest_group_id: guest_group.id } },
        headers: turbo_stream_headers

      form = Nokogiri::HTML(response.body).at_css("form##{Views::Guests::Form.dom_id(Guest.new)}")
      expect(response).to have_http_status(:unprocessable_content)
      expect(form.at_css("#guest_group_name")["value"]).to eq("Santos Family")
      expect(form.at_css("input[name='guest[guest_group_id]']")["value"]).to eq(guest_group.id.to_s)
    end
  end

  describe "PATCH /guest_groups/:guest_group_id/guests/:id" do
    let!(:guest) { create(:guest, event: event, first_name: "Ana", last_name: "Reyes") }

    it "moves the guest's row into the group in place, without refreshing the page" do
      patch guest_group_guest_path(guest_group, guest), headers: turbo_stream_headers

      expect(guest.reload.guest_group).to eq(guest_group)
      document = Nokogiri::HTML(response.body)
      expect(document.at_css("turbo-stream[action='remove'][target='#{Views::Guests::Row.dom_id(guest)}']")).to be_present
      prepend = document.at_css("turbo-stream[action='prepend'][target='#{Views::GuestGroups::Section.body_dom_id(guest_group)}']")
      expect(prepend.inner_html).to include(%(id="#{Views::Guests::Row.dom_id(guest)}"))
      expect(response.body).not_to include(%(action="refresh"))
      expect(response.body).to include("Ana Reyes added to Santos Family.")
    end

    it "refreshes the search results without the added guest" do
      other_match = create(:guest, event: event, first_name: "Anabel", last_name: "Cruz")

      patch guest_group_guest_path(guest_group, guest), params: { q: "ana" }, headers: turbo_stream_headers

      results = Nokogiri::HTML(response.body)
        .at_css("turbo-stream[action='update'][target='#{Views::GuestGroups::AddGuestPanel.results_dom_id(guest_group)}']")
      expect(results.css("li[id]").map { |node| node["id"] })
        .to contain_exactly(Views::GuestGroups::GuestSearchResults.row_dom_id(other_match))
    end

    it "puts the guest first in the group" do
      create(:guest, event: event, guest_group: guest_group)

      patch guest_group_guest_path(guest_group, guest), headers: turbo_stream_headers

      expect(event.invited_guests.where(guest_group: guest_group).order(:position, id: :desc).first).to eq(guest)
    end

    it "moves a guest out of another group" do
      previous_group = create(:guest_group, event: event)
      guest.update!(guest_group: previous_group)

      patch guest_group_guest_path(guest_group, guest), headers: turbo_stream_headers

      expect(guest.reload.guest_group).to eq(guest_group)
      document = Nokogiri::HTML(response.body)
      expect(document.at_css("##{Views::GuestGroups::RsvpSummary.dom_id(previous_group)}").text).to eq("0 of 0 attending")
      expect(document.at_css("##{Views::GuestGroups::RsvpSummary.dom_id(guest_group)}").text).to eq("0 of 1 attending")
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
