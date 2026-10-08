require "rails_helper"

RSpec.describe "Feature pages", type: :request do
  include Devise::Test::IntegrationHelpers

  before { host! "www.lvh.me" }

  FeaturePage.all.each do |feature_page|
    describe "GET #{feature_page.path}" do
      before { get feature_page.path }

      it "renders publicly with its keyword heading" do
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(feature_page.heading)
      end

      it "is indexable with its own title, description and canonical" do
        document = Nokogiri::HTML(response.body)
        expect(document.at_css("title").text).to eq(feature_page.title)
        expect(document.at_css('meta[name="description"]')["content"]).to eq(feature_page.meta_description)
        expect(document.at_css('meta[name="robots"]')["content"]).to eq("index,follow")
        expect(document.at_css('link[rel="canonical"]')["href"]).to eq("http://www.lvh.me#{feature_page.path}")
      end

      it "shows every FAQ question" do
        questions = Nokogiri::HTML(response.body).css("dt").map(&:text)
        expect(questions).to eq(feature_page.faqs.map(&:question))
      end

      it "includes software application and breadcrumb structured data" do
        types = Nokogiri::HTML(response.body).css('script[type="application/ld+json"]').map { |script| JSON.parse(script.text)["@type"] }
        expect(types).to contain_exactly("SoftwareApplication", "BreadcrumbList")
      end
    end
  end

  it "links every feature page from the landing page" do
    get root_path
    FeaturePage.all.each do |feature_page|
      expect(response.body).to include(%(href="#{feature_page.path}"))
    end
  end

  it "redirects feature pages on the app subdomain to www" do
    host! "app.lvh.me"
    get "/wedding-budget-planner"
    expect(response).to have_http_status(:moved_permanently)
    expect(response).to redirect_to("http://www.lvh.me/wedding-budget-planner")
  end

  it "renders for signed-in users too" do
    sign_in create(:user)
    get "/wedding-checklist"
    expect(response).to have_http_status(:ok)
  end
end
