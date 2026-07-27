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

  describe "PATCH /guests/:id (rsvp control)" do
    it "marks the guest as attending" do
      patch guest_path(guest), params: { guest: { rsvp_status: "attending" } }
      expect(guest.reload.rsvp_status).to eq("attending")
      expect(guest.rsvp_at).to be_present
    end

    it "marks the guest as declined" do
      patch guest_path(guest), params: { guest: { rsvp_status: "declined" } }
      expect(guest.reload.rsvp_status).to eq("declined")
    end

    it "takes the reply back" do
      guest.update!(rsvp_status: :attending)
      patch guest_path(guest), params: { guest: { rsvp_status: "no_reply" } }
      expect(guest.reload.rsvp_status).to eq("no_reply")
      expect(guest.rsvp_at).to be_nil
    end

    it "ignores an unknown status instead of erroring" do
      patch guest_path(guest), params: { guest: { rsvp_status: "maybe" } }
      expect(response).to have_http_status(:redirect)
      expect(guest.reload.rsvp_status).to eq("no_reply")
    end

    it "leaves the other attributes untouched" do
      patch guest_path(guest), params: { guest: { rsvp_status: "attending" } }
      expect(guest.reload.first_name).to be_present
      expect(guest.last_name).to be_present
    end

    it "re-renders the row and every filter count" do
      patch guest_path(guest), params: { guest: { rsvp_status: "attending" } }, as: :turbo_stream
      expect(response.body).to include("guest-row-#{guest.id}")
      expect(response.body).to include("guest-count-all", "guest-count-attending",
                                       "guest-count-declined", "guest-count-no_reply")
    end
  end

  describe "POST /guests" do
    it "ignores rsvp status at create time" do
      post guests_path, params: { guest: { first_name: "Bob", last_name: "Jones", rsvp_status: "attending" } }
      expect(event.guests.last.rsvp_status).to eq("no_reply")
    end
  end

  describe "GET /guests" do
    let!(:attending_guest) { create(:guest, :attending, event: event, first_name: "Ada", last_name: "Attending") }
    let!(:declined_guest) { create(:guest, :declined, event: event, first_name: "Sam", last_name: "Declined") }
    let!(:silent_guest) { create(:guest, event: event, first_name: "Pat", last_name: "Silent") }

    it "lists every guest by default" do
      get guests_path
      expect(response.body).to include("Attending", "Declined", "Silent")
    end

    it "filters down to guests who are attending" do
      get guests_path(rsvp: "attending")
      expect(response.body).to include("Ada")
      expect(response.body).not_to include("Sam", "Pat")
    end

    it "filters down to guests who declined" do
      get guests_path(rsvp: "declined")
      expect(response.body).to include("Sam")
      expect(response.body).not_to include("Ada", "Pat")
    end

    it "filters down to guests who have not replied" do
      get guests_path(rsvp: "no_reply")
      expect(response.body).to include("Pat")
      expect(response.body).not_to include("Ada", "Sam")
    end

    it "falls back to all guests for an unknown filter" do
      get guests_path(rsvp: "bogus")
      expect(response.body).to include("Ada", "Sam", "Pat")
    end

    it "shows a count on each filter" do
      get guests_path
      doc = Nokogiri::HTML(response.body)

      expect(doc.at_css("#guest-count-all").text).to eq("3")
      expect(doc.at_css("#guest-count-attending").text).to eq("1")
      expect(doc.at_css("#guest-count-declined").text).to eq("1")
      expect(doc.at_css("#guest-count-no_reply").text).to eq("1")
    end

    it "keeps the counts unfiltered while filtering the table" do
      get guests_path(rsvp: "attending")
      doc = Nokogiri::HTML(response.body)

      expect(doc.at_css("#guest-count-all").text).to eq("3")
      expect(doc.css("tbody tr").size).to eq(1)
    end

    # The RSVP column, the header, and the empty-row colspan have to move together.
    it "renders an rsvp control that lines up with the header" do
      get guests_path
      doc = Nokogiri::HTML(response.body)

      expect(doc.css("thead tr th").size).to eq(7)
      expect(doc.css("tbody tr").map { |tr| tr.css("td").size }).to all(eq(7))

      buttons = doc.css("tbody tr:first-child td button[name='guest[rsvp_status]']")
      expect(buttons.map { |b| b["value"] }).to eq(%w[attending declined no_reply])
    end

    describe "rsvp tooltips" do
      def tooltip_for(guest, status)
        doc = Nokogiri::HTML(response.body)
        button = doc.at_css("#guest-row-#{guest.id} button[value=#{status}]")
        button.ancestors("div[data-controller='ruby-ui--tooltip']").first
          .at_css("div[data-ruby-ui--tooltip-target=content]").text.squish
      end

      it "states the current answer and when it was given" do
        get guests_path
        expect(tooltip_for(attending_guest, "attending"))
          .to match(/\AAttendingReplied \w{3} \d{1,2}, \d{4}.*(PHT|UTC)\z/)
      end

      it "offers the action on the options not currently chosen" do
        get guests_path
        expect(tooltip_for(attending_guest, "declined")).to eq("Mark as declined")
        expect(tooltip_for(attending_guest, "no_reply")).to eq("Clear reply")
      end

      it "says no reply yet without a date when the guest has not answered" do
        get guests_path
        expect(tooltip_for(silent_guest, "no_reply")).to eq("No reply yet")
        expect(tooltip_for(silent_guest, "attending")).to eq("Mark as attending")
      end
    end

    it "marks the active rsvp button as pressed" do
      get guests_path
      doc = Nokogiri::HTML(response.body)
      row = doc.at_css("#guest-row-#{attending_guest.id}")

      pressed = row.css("button[aria-pressed=true]")
      expect(pressed.size).to eq(1)
      expect(pressed.first["value"]).to eq("attending")
    end

    it "spans the full width on the empty state" do
      event.guests.destroy_all
      get guests_path
      doc = Nokogiri::HTML(response.body)

      expect(doc.at_css("#guests-empty-row td")["colspan"]).to eq("7")
    end
  end
end
