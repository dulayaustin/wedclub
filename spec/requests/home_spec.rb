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

      it "renders the wedclub logo mark in the header" do
        get root_path
        header = Nokogiri::HTML(response.body).at_css("header")
        expect(header.at_css("svg[aria-label^='Wedclub mark']")).to be_present
      end

      it "links digested favicons so browsers refetch them when the logo changes" do
        get root_path
        icon_hrefs = Nokogiri::HTML(response.body).css("link[rel='icon']").map { |link| link["href"] }
        expect(icon_hrefs).to contain_exactly(match(%r{\A/assets/wedclub-icon-\w+\.png\z}), match(%r{\A/assets/wedclub-icon-\w+\.svg\z}))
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

      it "shows the profile menu with the user's identity and sign out" do
        get root_path
        expect(response.body).to include(ERB::Util.html_escape(user.full_name))
        expect(response.body).to include(ERB::Util.html_escape(user.email))
        expect(response.body).to include("Sign Out")
      end

      it "falls back to the user's initials when no avatar is attached" do
        get root_path
        expect(response.body).to include(user.initials)
      end

      it "renders the avatar image when one is attached" do
        user.avatar.attach(
          io:           StringIO.new("fake-bytes"),
          filename:     "avatar.png",
          content_type: "image/png"
        )

        get root_path
        expect(response.body).to include(rails_blob_path(user.avatar, disposition: :inline))
      end
    end
  end
end
