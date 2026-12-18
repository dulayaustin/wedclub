require "rails_helper"

RSpec.describe "Guest plus ones", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account) }
  let!(:event) { create(:event, account: account) }
  let!(:guest) do
    create(:guest, event: event, first_name: "Josefina", last_name: "Reyes", allow_plus_one: true,
                   plus_one_first_name: "Leo", plus_one_last_name: "Cruz")
  end

  def document = Nokogiri::HTML(response.body)

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "GET /guests" do
    it "marks every plus one row but offers no edit or delete" do
      unnamed = create(:guest, event: event, allow_plus_one: true)

      get guests_path

      [ guest, unnamed ].each do |host|
        plus_one_row = document.at_css("##{Views::Guests::Row.plus_one_dom_id(host)}")
        expect(plus_one_row.at_css("[role='img'][aria-label='Plus one']")).to be_present
        expect(plus_one_row.css("[aria-label='Edit'], [aria-label='Edit plus one'], [aria-label='Delete'], [aria-label='Actions']")).to be_empty
      end
    end
  end

  describe "plus one rsvp buttons" do
    def plus_one_row = document.at_css("##{Views::Guests::Row.plus_one_dom_id(guest)}")

    def plus_one_buttons = plus_one_row.css("button[name='guest[plus_one_rsvp_status]']")

    it "offers attending and declined, never no reply, and only once the plus one is named" do
      guest.update!(rsvp_status: :attending)
      unnamed = create(:guest, :attending, event: event, allow_plus_one: true)

      get guests_path

      expect(plus_one_buttons.map { |button| button["value"] }).to eq(%w[attending declined])
      expect(plus_one_buttons.none? { |button| button.key?("disabled") }).to be(true)
      unnamed_row = document.at_css("##{Views::Guests::Row.plus_one_dom_id(unnamed)}")
      expect(unnamed_row.css("button[name='guest[plus_one_rsvp_status]']")).to be_empty
    end

    it "disables attending while the guest is not attending" do
      guest.update!(rsvp_status: :declined)

      get guests_path

      attending, declined = plus_one_buttons
      expect(attending.key?("disabled")).to be(true)
      expect(declined.key?("disabled")).to be(false)
    end

    it "answers for the plus one and refreshes the row and counts" do
      guest.update!(rsvp_status: :attending)

      patch guest_path(guest), params: { guest: { plus_one_rsvp_status: "declined" } }, as: :turbo_stream

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(%(target="#{Views::Guests::Row.dom_id(guest)}"), %(target="#{Views::Guests::RsvpCount.dom_id("attending")}"))
      expect(guest.reload).to be_rsvp_attending
      expect(guest.plus_one).to be_rsvp_declined
    end

    it "ignores no reply and unknown answers for the plus one" do
      guest.update!(rsvp_status: :attending)

      %w[no_reply maybe].each do |status|
        patch guest_path(guest), params: { guest: { plus_one_rsvp_status: status } }, as: :turbo_stream
        expect(guest.reload.plus_one).to be_rsvp_attending
      end
    end

    it "follows the guest from attending to declined but not back" do
      guest.update!(rsvp_status: :attending)

      patch guest_path(guest), params: { guest: { rsvp_status: "declined" } }, as: :turbo_stream
      expect(guest.reload.plus_one).to be_rsvp_declined

      patch guest_path(guest), params: { guest: { rsvp_status: "attending" } }, as: :turbo_stream
      expect(guest.reload).to be_rsvp_attending
      expect(guest.plus_one).to be_rsvp_declined
    end
  end
end
