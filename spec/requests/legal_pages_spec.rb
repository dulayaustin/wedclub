require "rails_helper"

RSpec.describe "Legal pages", type: :request do
  include Devise::Test::IntegrationHelpers

  before { host! "www.lvh.me" }

  {
    "/privacy" => Views::LegalPages::Privacy,
    "/terms" => Views::LegalPages::Terms
  }.each do |path, view_class|
    describe "GET #{path}" do
      before { get path }

      it "renders publicly" do
        expect(response).to have_http_status(:ok)
      end

      it "is indexable with its own title, description and canonical" do
        document = Nokogiri::HTML(response.body)
        expect(document.at_css("title").text).to eq(view_class::TITLE)
        expect(document.at_css('meta[name="description"]')["content"]).to eq(view_class::DESCRIPTION)
        expect(document.at_css('meta[name="robots"]')["content"]).to eq("index,follow")
        expect(document.at_css('link[rel="canonical"]')["href"]).to eq("http://www.lvh.me#{path}")
      end

      it "names the Data Privacy Act of 2012" do
        expect(Nokogiri::HTML(response.body).text).to include("Data Privacy Act of 2012")
      end
    end

    it "redirects #{path} on the app subdomain to www" do
      host! "app.lvh.me"
      get path
      expect(response).to have_http_status(:moved_permanently)
      expect(response).to redirect_to("http://www.lvh.me#{path}")
    end
  end

  it "lists every data subject right in the privacy policy" do
    get "/privacy"
    rights = Nokogiri::HTML(response.body).css("dt").map(&:text)
    expect(rights).to include(
      "To be informed", "To access", "To object", "To erasure or blocking",
      "To rectification", "To data portability", "To damages", "To file a complaint"
    )
  end

  it "describes each marketing email category in the privacy policy" do
    get "/privacy"
    terms = Nokogiri::HTML(response.body).css("dt").map(&:text)
    expect(terms).to include(*EmailSubscription::CATEGORY_NAMES.values)
    expect(response.body).to include("Settings › Email Preferences")
  end

  it "links both legal pages from the landing page footer" do
    get root_path
    expect(response.body).to include(%(href="/privacy"), %(href="/terms"))
  end

  it "links both legal pages from the sign-up consent checkbox" do
    get new_user_registration_path
    label = Nokogiri::HTML(response.body).at_css('label[for="user_terms_accepted"]')
    expect(label.css("a").map { |link| link["href"] }).to contain_exactly("/terms", "/privacy")
  end

  it "renders for signed-in users too" do
    sign_in create(:user)
    get "/privacy"
    expect(response).to have_http_status(:ok)
  end
end
