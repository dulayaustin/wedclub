require "rails_helper"

RSpec.describe "SEO", type: :request do
  include Devise::Test::IntegrationHelpers

  def json_ld_entries
    Nokogiri::HTML(response.body).css('script[type="application/ld+json"]').map { |script| JSON.parse(script.text) }
  end

  describe "GET /robots.txt" do
    it "allows crawling and points at the www sitemap on www" do
      host! "www.lvh.me"
      get "/robots.txt"

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("text/plain")
      expect(response.body).to include("Allow: /")
      expect(response.body).to include("Sitemap: http://www.lvh.me/sitemap.xml")
    end

    it "disallows everything on the app subdomain" do
      host! "app.lvh.me"
      get "/robots.txt"

      expect(response.body).to include("Disallow: /\n")
      expect(response.body).not_to include("Sitemap:")
    end
  end

  describe "GET /sitemap.xml" do
    before do
      host! "www.lvh.me"
      get "/sitemap.xml"
    end

    let(:locations) { Nokogiri::XML(response.body).remove_namespaces!.css("url loc").map(&:text) }

    it "returns xml" do
      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("application/xml")
    end

    it "lists the home page, every feature page, the contact page and the legal pages on www" do
      expected = [ "http://www.lvh.me/" ] +
        FeaturePage.all.map { |feature_page| "http://www.lvh.me#{feature_page.path}" } +
        [ "http://www.lvh.me/contact", "http://www.lvh.me/privacy", "http://www.lvh.me/terms" ]
      expect(locations).to match_array(expected)
    end
  end

  describe "home page meta" do
    before do
      host! "www.lvh.me"
      get root_path
    end

    it "is indexable with a keyword title and description" do
      expect(response.body).to include("<title>#{Views::Home::Landing::TITLE}</title>")
      expect(response.body).to include('<meta name="robots" content="index,follow">')
      expect(response.body).to include(%(<meta name="description" content="#{Views::Home::Landing::DESCRIPTION}">))
    end

    it "declares the www canonical and open graph tags" do
      expect(response.body).to include('<link rel="canonical" href="http://www.lvh.me/">')
      expect(response.body).to include('<meta property="og:url" content="http://www.lvh.me/">')
      expect(response.body).to include('<meta property="og:image" content="http://www.lvh.me/og-image.png">')
    end

    it "marks the page language as Philippine English" do
      expect(response.body).to include('<html lang="en-PH">')
    end

    it "describes Wedclub as a free application in structured data" do
      application = json_ld_entries.find { |entry| entry["@type"] == "SoftwareApplication" }
      expect(application.dig("offers", "price")).to eq("0")
      expect(application.dig("offers", "priceCurrency")).to eq("PHP")
      expect(json_ld_entries.map { |entry| entry["@type"] }).to include("WebSite", "Organization")
    end
  end

  describe "authenticated pages" do
    let(:user) { create(:user) }
    let(:account) { create(:account) }
    let!(:event) { create(:event, account: account) }

    before do
      account.account_users.create!(user: user, owner: true)
      sign_in user
      post account_session_path, params: { account_id: account.id }
    end

    it "are not indexable" do
      get guests_path
      expect(response.body).to include('<meta name="robots" content="noindex,nofollow">')
      expect(response.body).not_to include('rel="canonical"')
      expect(response.body).not_to include("application/ld+json")
    end
  end
end
