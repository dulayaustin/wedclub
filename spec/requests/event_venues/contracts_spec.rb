require "rails_helper"

RSpec.describe "EventVenues::Contracts", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user)         { create(:user) }
  let!(:account)     { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)       { create(:event, account: account) }
  let!(:event_venue) { create(:event_venue, :booked, event: event, name: "Grand Ballroom") }

  before do
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  def upload
    Rack::Test::UploadedFile.new(StringIO.new("fake-bytes"), "image/png", original_filename: "contract.png")
  end

  describe "PATCH /event_venues/:event_venue_id/contract" do
    it "attaches the contract and refreshes the attachment region for the submitting form" do
      patch event_venue_contract_path(event_venue),
        params:  { event_venue: { contract: upload }, form_id: "custom-form-id" },
        headers: { "Accept" => "text/vnd.turbo-stream.html" }

      expect(response).to have_http_status(:success)
      expect(event_venue.reload.contract).to be_attached
      expect(response.body).to include(%(id="custom-form-id-attachment"))
      expect(response.body).to include("contract.png")
    end

    it "still succeeds when no form_id is supplied" do
      patch event_venue_contract_path(event_venue),
        params:  { event_venue: { contract: upload } },
        headers: { "Accept" => "text/vnd.turbo-stream.html" }

      expect(response).to have_http_status(:success)
      expect(event_venue.reload.contract).to be_attached
    end

    it "does not purge the existing contract when submitted with no file" do
      event_venue.contract.attach(io: StringIO.new("bytes"), filename: "existing.png", content_type: "image/png")

      patch event_venue_contract_path(event_venue),
        params:  { event_venue: { contract: "" }, form_id: "f1" },
        headers: { "Accept" => "text/vnd.turbo-stream.html" }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(event_venue.reload.contract).to be_attached
      expect(response.body).to include("Please choose a file to upload.")
    end
  end
end
