require 'rails_helper'

RSpec.describe "Home", type: :request do
  include Devise::Test::IntegrationHelpers

  describe "GET /" do
    context "when not signed in" do
      it "returns http success without redirecting to login" do
        get root_path
        expect(response).to have_http_status(:success)
      end

      it "shows the public sign in and sign up calls to action" do
        get root_path
        expect(response.body).to include("Sign In")
        expect(response.body).to include("Get Started")
      end
    end

    context "when signed in" do
      let(:user) { create(:user) }

      before { sign_in user }

      it "returns http success" do
        get root_path
        expect(response).to have_http_status(:success)
      end

      it "shows the open app call to action" do
        get root_path
        expect(response.body).to include("Open App")
      end
    end
  end
end
