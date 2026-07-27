require 'rails_helper'

RSpec.describe "Guests", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account) }
  let!(:event) { create(:event, account: account) }
  let(:guest) { create(:guest, event: event) }

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "PATCH /guests/:id (attendance toggle)" do
    it "stamps the arrival time when checked" do
      patch guest_path(guest), params: { guest: { attended: "1" } }
      expect(guest.reload.attended_at).to be_present
    end

    it "clears the arrival time when unchecked" do
      guest.update!(attended_at: Time.current)
      patch guest_path(guest), params: { guest: { attended: "0" } }
      expect(guest.reload.attended_at).to be_nil
    end

    it "leaves the other attributes untouched" do
      patch guest_path(guest), params: { guest: { attended: "1" } }
      expect(guest.reload.first_name).to be_present
      expect(guest.last_name).to be_present
    end

    it "re-renders the row and every filter count" do
      patch guest_path(guest), params: { guest: { attended: "1" } }, as: :turbo_stream
      expect(response.body).to include("guest-row-#{guest.id}")
      expect(response.body).to include("guest-count-all", "guest-count-attended", "guest-count-pending")
    end
  end

  describe "POST /guests" do
    it "ignores attendance at create time" do
      post guests_path, params: { guest: { first_name: "Bob", last_name: "Jones", attended: "1" } }
      expect(event.guests.last.attended_at).to be_nil
    end
  end

  describe "GET /guests" do
    let!(:attended_guest) { create(:guest, :attended, event: event, first_name: "Ada", last_name: "Arrived") }
    let!(:pending_guest) { create(:guest, event: event, first_name: "Pat", last_name: "Pending") }

    it "lists every guest by default" do
      get guests_path
      expect(response.body).to include("Arrived", "Pending")
    end

    it "filters down to checked-in guests" do
      get guests_path(attendance: "attended")
      expect(response.body).to include("Arrived")
      expect(response.body).not_to include("Pending")
    end

    it "filters down to guests who have not checked in" do
      get guests_path(attendance: "pending")
      expect(response.body).to include("Pending")
      expect(response.body).not_to include("Arrived")
    end

    it "falls back to all guests for an unknown filter" do
      get guests_path(attendance: "bogus")
      expect(response.body).to include("Arrived", "Pending")
    end

    it "shows a count on each filter" do
      get guests_path
      doc = Nokogiri::HTML(response.body)

      expect(doc.at_css("#guest-count-all").text).to eq("2")
      expect(doc.at_css("#guest-count-attended").text).to eq("1")
      expect(doc.at_css("#guest-count-pending").text).to eq("1")
    end

    it "keeps the counts unfiltered while filtering the table" do
      get guests_path(attendance: "attended")
      doc = Nokogiri::HTML(response.body)

      expect(doc.at_css("#guest-count-all").text).to eq("2")
      expect(doc.css("tbody tr").size).to eq(1)
    end

    # The attendance column, the header, and the empty-row colspan have to move together.
    it "renders a checkbox cell that lines up with the header" do
      get guests_path
      doc = Nokogiri::HTML(response.body)

      expect(doc.css("thead tr th").size).to eq(7)
      expect(doc.css("tbody tr").map { |tr| tr.css("td").size }).to all(eq(7))

      checkbox = doc.at_css("tbody tr td input[type=checkbox]")
      expect(checkbox["name"]).to eq("guest[attended]")
      expect(checkbox.ancestors("td")).to be_present
    end

    it "spans the full width on the empty state" do
      event.guests.destroy_all
      get guests_path
      doc = Nokogiri::HTML(response.body)

      expect(doc.at_css("#guests-empty-row td")["colspan"]).to eq("7")
    end
  end
end
