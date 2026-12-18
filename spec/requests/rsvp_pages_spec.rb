require "rails_helper"

RSpec.describe "RSVP page settings", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account).tap { |record| record.account_users.create!(user: user, owner: true) } }
  let!(:event) { create(:event, account: account, title: "Ana & Miguel", hashtag: "#AnaLovesMiguel", event_date: Time.utc(2027, 2, 19, 16)) }

  before do
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  it "suggests a link before the page is switched on, without offering it for sharing" do
    get rsvp_page_path

    document = Nokogiri::HTML(response.body)
    expect(document.at_css("#rsvp_page_slug")["value"]).to eq("analovesmiguel-022027")
    expect(document.at_css("input[aria-label='RSVP link']")).to be_nil
  end

  it "switches the page on and shows the link to share" do
    patch rsvp_page_path, params: { rsvp_page: { enabled: "1", slug: "" } }, as: :turbo_stream

    expect(event.reload.rsvp_page).to have_attributes(enabled: true, slug: "analovesmiguel-022027")
    expect(response.body).to include("http://www.example.com/rsvp/analovesmiguel-022027", 'action="toast"')
  end

  it "asks guests for contact details unless switched off, explaining why" do
    get rsvp_page_path

    document = Nokogiri::HTML(response.body)
    expect(document.at_css("#rsvp_page_collects_contact_details").key?("checked")).to be(true)
    expect(document.text).to include("Ask for Email and Phone", "This helps you contact your guests.")

    patch rsvp_page_path, params: { rsvp_page: { collects_contact_details: "0" } }, as: :turbo_stream
    expect(event.reload.rsvp_page.collects_contact_details).to be(false)

    patch rsvp_page_path, params: { rsvp_page: { collects_contact_details: "1" } }, as: :turbo_stream
    expect(event.reload.rsvp_page.collects_contact_details).to be(true)
  end

  it "chooses the ceremony and reception times shown to guests" do
    get rsvp_page_path

    document = Nokogiri::HTML(response.body)
    %w[ceremony reception].each do |role|
      group = document.at_css("[aria-labelledby='rsvp_page_#{role}_time_lead_minutes_label']")
      expect(group.css("button").map(&:text)).to eq([ "Exact time", "30 mins earlier", "1 hr earlier" ])
      expect(group.at_css("button[aria-pressed='true']").text).to eq("Exact time")
    end

    patch rsvp_page_path, params: { rsvp_page: { ceremony_time_lead_minutes: "30", reception_time_lead_minutes: "60" } }, as: :turbo_stream
    expect(event.reload.rsvp_page).to have_attributes(ceremony_time_lead_minutes: 30, reception_time_lead_minutes: 60)

    patch rsvp_page_path, params: { rsvp_page: { ceremony_time_lead_minutes: "", reception_time_lead_minutes: "0" } }, as: :turbo_stream
    expect(event.reload.rsvp_page).to have_attributes(ceremony_time_lead_minutes: 30, reception_time_lead_minutes: 0)

    patch rsvp_page_path, params: { rsvp_page: { ceremony_time_lead_minutes: "45" } }, as: :turbo_stream
    expect(response).to have_http_status(:unprocessable_content)
    expect(event.reload.rsvp_page.ceremony_time_lead_minutes).to eq(30)
  end

  it "suggests closing a month before the event and saves the chosen date" do
    get rsvp_page_path
    expect(Nokogiri::HTML(response.body).at_css("#rsvp_page_closes_on")["value"]).to eq("2027-01-20")

    patch rsvp_page_path, params: { rsvp_page: { enabled: "1", closes_on: "2027-02-01" } }, as: :turbo_stream
    expect(event.reload.rsvp_page.closes_on).to eq(Date.new(2027, 2, 1))

    patch rsvp_page_path, params: { rsvp_page: { closes_on: "" } }, as: :turbo_stream
    expect(event.reload.rsvp_page.closes_on).to be_nil
    get rsvp_page_path
    expect(Nokogiri::HTML(response.body).at_css("#rsvp_page_closes_on")["value"]).to be_nil
  end

  it "shows the share link in its own card beside the settings, refreshed after each save" do
    event.create_rsvp_page!(enabled: true, slug: "ana")

    get rsvp_page_path

    document = Nokogiri::HTML(response.body)
    share_card = document.at_css("##{Views::RsvpPages::ShareCard.dom_id}")
    expect(share_card.text).to include("Share this link with your guests")
    expect(share_card.at_css("input[aria-label='RSVP link']")["value"]).to eq("http://www.example.com/rsvp/ana")
    expect(document.at_css("##{Views::RsvpPages::Form.dom_id} input[aria-label='RSVP link']")).to be_nil

    patch rsvp_page_path, params: { rsvp_page: { enabled: "1", slug: "ana-miguel" } }, as: :turbo_stream
    expect(response.body).to include(%(target="#{Views::RsvpPages::ShareCard.dom_id}"), "http://www.example.com/rsvp/ana-miguel")

    patch rsvp_page_path, params: { rsvp_page: { enabled: "0" } }, as: :turbo_stream
    share_card_stream = Nokogiri::HTML(response.body).at_css("turbo-stream[target='#{Views::RsvpPages::ShareCard.dom_id}'] template")
    expect(Nokogiri::HTML(share_card_stream.inner_html).at_css("input[aria-label='RSVP link']")).to be_nil
  end

  it "keeps sharing the saved link while a change is rejected" do
    event.create_rsvp_page!(enabled: true, slug: "ana")
    create(:rsvp_page, slug: "taken")

    patch rsvp_page_path, params: { rsvp_page: { enabled: "1", slug: "taken" } }

    expect(response).to have_http_status(:unprocessable_content)
    share_card = Nokogiri::HTML(response.body).at_css("##{Views::RsvpPages::ShareCard.dom_id}")
    expect(share_card.at_css("input[aria-label='RSVP link']")["value"]).to eq("http://www.example.com/rsvp/ana")
  end

  it "rejects a link another event uses" do
    create(:rsvp_page, slug: "taken")
    patch rsvp_page_path, params: { rsvp_page: { enabled: "1", slug: "Taken" } }, as: :turbo_stream

    expect(response).to have_http_status(:unprocessable_content)
    expect(event.reload.rsvp_page).to be_nil
  end

  it "redirects back to the settings page over html, or shows the errors there" do
    patch rsvp_page_path, params: { rsvp_page: { enabled: "1", slug: "ana" } }
    expect(response).to redirect_to(rsvp_page_path)

    create(:rsvp_page, slug: "taken")
    patch rsvp_page_path, params: { rsvp_page: { enabled: "1", slug: "taken" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("has already been taken", "RSVP Settings")
  end

  it "is linked from the guests menu, not from the guest list itself" do
    get guests_path

    document = Nokogiri::HTML(response.body)
    expect(document.css("[data-sidebar='menu-sub'] a[href='#{rsvp_page_path}']")).to be_present
    expect(document.text).not_to include("Accept RSVPs Online")
  end

  it "refuses employees with limited access" do
    business = create(:account, :business)
    business.account_users.create!(user: create(:user), owner: true)
    employee = create(:user)
    business.account_users.create!(user: employee, owner: false, access_level: :limited)
    business_event = create(:event, account: business)
    business_event.event_members.create!(user: employee)
    sign_in employee
    post account_session_path, params: { account_id: business.id }

    patch rsvp_page_path, params: { rsvp_page: { enabled: "1" } }, as: :turbo_stream
    expect(response).to have_http_status(:forbidden)

    get guests_path
    submenu_paths = Nokogiri::HTML(response.body).css("[data-sidebar='menu-sub'] a, [role='menuitem']").map { |link| link["href"] }
    expect(submenu_paths).to include(guests_path)
    expect(submenu_paths).not_to include(rsvp_page_path)
  end
end
