require "rails_helper"

RSpec.describe "AddressOptions", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }

  describe "GET /address_options" do
    context "when signed out" do
      it "redirects to sign in" do
        get address_options_path
        expect(response).to have_http_status(:redirect)
      end
    end

    context "when signed in" do
      before { sign_in user }

      it "returns PH provinces with codes" do
        get address_options_path, params: { country: "PH" }, as: :json

        expect(response).to have_http_status(:success)
        options = response.parsed_body["options"]
        expect(options).to be_present
        expect(options).to all(include("value", "code"))
        expect(options.map { |o| o["value"] }).to include("Cebu")
      end

      it "returns a province's cities" do
        province_code = AddressOptions.province_code_for("Cebu")

        get address_options_path, params: { country: "PH", state: province_code }, as: :json

        expect(response).to have_http_status(:success)
        options = response.parsed_body["options"]
        expect(options).to be_present
        expect(options).to all(include("value"))
      end

      it "returns an empty list for a non-structured country" do
        get address_options_path, params: { country: "US" }, as: :json

        expect(response).to have_http_status(:success)
        expect(response.parsed_body["options"]).to eq([])
      end
    end
  end
end
