require "rails_helper"

RSpec.describe "RSVP page settings", type: :request do
  include Devise::Test::IntegrationHelpers
  include ActiveSupport::Testing::TimeHelpers

  before { travel_to(Time.utc(2026, 12, 1)) }
  after { travel_back }

  let(:user) { create(:user) }
  let(:account) { create(:account).tap { |record| record.account_users.create!(user: user, owner: true) } }
  let!(:event) { create(:event, account: account, title: "Ana & Miguel", hashtag: "#AnaLovesMiguel", event_date: Time.utc(2027, 2, 19, 16)) }

  before do
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  it "shows only the page link and the switch while the page is off, saving them as soon as they change" do
    get rsvp_page_path

    document = Nokogiri::HTML(response.body)
    expect(document.at_css("#rsvp-page-form form")["data-controller"].split).to include("inline-save")
    expect(document.at_css("#rsvp_page_enabled")["data-action"]).to end_with("change->inline-save#save")
    expect(document.css("#rsvp-page-form input:not([type=hidden])").map { |input| input["id"] }).to eq([ "rsvp_page_slug", "rsvp_page_enabled" ])
    expect(document.at_css("#rsvp-page-form button[type=submit]")).to be_nil
    expect(document.at_css("input[aria-label='RSVP link']")).to be_nil
  end

  it "locks the switch off once the event day has come" do
    event.create_rsvp_page!(enabled: false)

    travel_to(Time.find_zone("Asia/Manila").local(2027, 2, 20, 9))
    get rsvp_page_path
    switch = Nokogiri::HTML(response.body).at_css("#rsvp_page_enabled")
    expect(switch.key?("disabled")).to be(true)
    expect(switch.key?("checked")).to be(false)
    expect(response.body).to include("Your event day has come, so online RSVPs are closed for good.")

    patch rsvp_page_path, params: { rsvp_page: { enabled: "1" } }, as: :turbo_stream
    expect(response).to have_http_status(:unprocessable_content)
    expect(event.reload.rsvp_page).not_to be_enabled
  end

  it "gives each setting its own form and refreshes only the setting that was saved" do
    event.create_rsvp_page!(enabled: true)
    get rsvp_page_path

    forms = Nokogiri::HTML(response.body).css("#rsvp-page-form form")
    expect(forms.map { |form| form["id"] }).to eq(Views::RsvpPages::Setting::ATTRIBUTES.map { |attribute| Views::RsvpPages::Setting.dom_id(attribute) })
    expect(forms.map { |form| form.css("[name^='rsvp_page[']:not([data-carry-field-target])").map { |input| input["name"] }.uniq.size }).to all(eq(1))

    stream_targets = -> { Nokogiri::HTML(response.body).css("turbo-stream[action=replace]").map { |stream| stream["target"] } }

    patch rsvp_page_path, params: { rsvp_page: { closes_on: "2027-01-15" } }, as: :turbo_stream
    expect(stream_targets.call).to eq([ Views::RsvpPages::Setting.dom_id(:closes_on), Views::RsvpPages::ShareCard.dom_id ])

    patch rsvp_page_path, params: { rsvp_page: { enabled: "0" } }, as: :turbo_stream
    expect(stream_targets.call).to eq([ Views::RsvpPages::Form.dom_id, Views::RsvpPages::ShareCard.dom_id ])
  end

  it "refreshes the whole form when a save fails on another setting, so its error shows" do
    event.create_rsvp_page!(enabled: true, closes_on: Date.new(2027, 1, 20))
    travel_to(Time.find_zone("Asia/Manila").local(2027, 1, 21, 9))

    patch rsvp_page_path, params: { rsvp_page: { collects_contact_details: "0" } }, as: :turbo_stream

    expect(response).to have_http_status(:unprocessable_content)
    rendered = Nokogiri::HTML(Nokogiri::HTML(response.body).at_css("turbo-stream[action=replace][target='#{Views::RsvpPages::Form.dom_id}'] template").inner_html)
    expect(rendered.at_css("#rsvp_page_closes_on").ancestors("[data-controller~='ruby-ui--form-field']").first.text).to include("has already passed")
  end

  it "saves each setting as soon as it changes" do
    event.create_rsvp_page!(enabled: true)
    get rsvp_page_path

    document = Nokogiri::HTML(response.body)
    expect(document.at_css("#rsvp_page_closes_on")["data-action"]).to include("change->inline-save#saveLater", "blur->inline-save#savePending")
    expect(document.at_css("#rsvp_page_collects_contact_details")["data-action"]).to eq("change->inline-save#save")
    expect(document.css("[data-controller='ruby-ui--toggle-group']").map { |group| group["data-action"] }).to all(include("click->inline-save#save"))
  end

  it "shows the page link first, lockable until unlocked while online RSVPs are off" do
    event.create_rsvp_page!(slug: "ana")
    get rsvp_page_path

    document = Nokogiri::HTML(response.body)
    form = document.at_css("##{Views::RsvpPages::Form.dom_id}")
    expect(form.element_children.first["id"]).to eq(Views::RsvpPages::Setting.dom_id(:slug))
    slug = document.at_css("#rsvp_page_slug")
    expect(slug.key?("disabled")).to be(true)
    expect(slug["value"]).to eq("ana")
    expect(slug["data-action"]).to include("change->inline-save#save keydown.enter->inline-save#commit:prevent")
    expect(document.at_css("[data-controller='field-lock'] button[aria-label='Unlock page link']")).to be_present

    patch rsvp_page_path, params: { rsvp_page: { slug: "ana-miguel" } }, as: :turbo_stream
    expect(event.reload.rsvp_page.slug).to eq("ana-miguel")

    create(:rsvp_page, slug: "taken")
    patch rsvp_page_path, params: { rsvp_page: { slug: "taken" } }, as: :turbo_stream
    expect(response).to have_http_status(:unprocessable_content)
    rejected = Nokogiri::HTML(Nokogiri::HTML(response.body).at_css("template").inner_html)
    expect(rejected.at_css("#rsvp_page_slug").key?("disabled")).to be(false)
    expect(rejected.at_css("button[aria-label='Lock page link']")).to be_present
  end

  it "sends an unlocked page link along with the switch, so switching on right after typing keeps it" do
    event.create_rsvp_page!
    get rsvp_page_path

    switch_area = Nokogiri::HTML(response.body).at_css("[data-controller='carry-field']")
    expect(switch_area["data-carry-field-source-id-value"]).to eq("rsvp_page_slug")
    carried = switch_area.at_css("input[type=hidden][name='rsvp_page[slug]']")
    expect(carried.key?("disabled")).to be(true)
    expect(switch_area.at_css("#rsvp_page_enabled")["data-action"]).to eq("change->carry-field#carry change->inline-save#save")

    patch rsvp_page_path, params: { rsvp_page: { enabled: "1", slug: "ana-miguel" } }, as: :turbo_stream
    expect(response).to have_http_status(:ok)
    patch rsvp_page_path, params: { rsvp_page: { slug: "ana-miguel" } }, as: :turbo_stream
    expect(response).to have_http_status(:ok)
    expect(event.reload.rsvp_page).to have_attributes(enabled: true, slug: "ana-miguel")
  end

  it "suggests the page link before one is saved" do
    get rsvp_page_path

    slug = Nokogiri::HTML(response.body).at_css("#rsvp_page_slug")
    expect(slug["value"]).to be_nil
    expect(slug["placeholder"]).to eq("analovesmiguel-022027")
  end

  it "keeps the page link fixed while online RSVPs are on" do
    event.create_rsvp_page!(enabled: true, slug: "ana")
    get rsvp_page_path

    document = Nokogiri::HTML(response.body)
    expect(document.at_css("#rsvp_page_slug").key?("disabled")).to be(true)
    expect(document.at_css("[data-controller='field-lock']")).to be_nil
    expect(document.at_css("button[aria-label='Unlock page link']")).to be_nil

    patch rsvp_page_path, params: { rsvp_page: { slug: "ana-miguel" } }, as: :turbo_stream
    expect(response).to have_http_status(:unprocessable_content)
    expect(event.reload.rsvp_page.slug).to eq("ana")
    expect(response.body).to include("can&#39;t be changed while online RSVPs are on")
    rejected = Nokogiri::HTML(Nokogiri::HTML(response.body).at_css("template").inner_html).at_css("#rsvp_page_slug")
    expect(rejected).to have_attributes(attributes: include("disabled"))
    expect(rejected["value"]).to eq("ana")

    patch rsvp_page_path, params: { rsvp_page: { enabled: "0" } }, as: :turbo_stream
    rendered = Nokogiri::HTML(Nokogiri::HTML(response.body).at_css("turbo-stream[target='#{Views::RsvpPages::Form.dom_id}'] template").inner_html)
    expect(rendered.at_css("button[aria-label='Unlock page link']")).to be_present
  end

  it "switches the page on and shows the link to share" do
    patch rsvp_page_path, params: { rsvp_page: { enabled: "1", slug: "" } }, as: :turbo_stream

    expect(event.reload.rsvp_page).to have_attributes(enabled: true, slug: "analovesmiguel-022027")
    expect(response.body).to include("http://www.example.com/rsvp/analovesmiguel-022027", 'action="toast"')
  end

  it "saves onto the page another request created first, instead of failing" do
    allow_any_instance_of(RsvpPagesController).to receive(:rsvp_page_params).and_wrap_original do |original_method|
      RsvpPage.create!(event: event) unless RsvpPage.exists?(event: event)
      original_method.call
    end

    patch rsvp_page_path, params: { rsvp_page: { enabled: "1" } }, as: :turbo_stream

    expect(response).to have_http_status(:ok)
    expect(RsvpPage.where(event: event).pluck(:enabled)).to eq([ true ])
  end

  it "asks guests for contact details unless switched off, explaining why" do
    event.create_rsvp_page!(enabled: true)
    get rsvp_page_path

    document = Nokogiri::HTML(response.body)
    expect(document.at_css("#rsvp_page_collects_contact_details").key?("checked")).to be(true)
    expect(document.text).to include("Ask for Email", "This helps you contact your guests.")
    expect(document.text).not_to include("Phone")

    patch rsvp_page_path, params: { rsvp_page: { collects_contact_details: "0" } }, as: :turbo_stream
    expect(event.reload.rsvp_page.collects_contact_details).to be(false)

    patch rsvp_page_path, params: { rsvp_page: { collects_contact_details: "1" } }, as: :turbo_stream
    expect(event.reload.rsvp_page.collects_contact_details).to be(true)
  end

  it "chooses the ceremony and reception times shown to guests" do
    event.create_rsvp_page!(enabled: true)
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

  it "shows the time guests see for each booked venue, updating it as the lead changes" do
    event.create_rsvp_page!(enabled: true, ceremony_time_lead_minutes: 30)
    create(:event_venue, :booked, event: event, role: :ceremony, start_at: Time.find_zone("Asia/Manila").local(2027, 2, 19, 16))
    get rsvp_page_path

    document = Nokogiri::HTML(response.body)
    ceremony = document.at_css("##{Views::RsvpPages::Setting.dom_id(:ceremony_time_lead_minutes)}")
    expect(ceremony.at_css("[data-controller='time-lead-preview'] [data-time-lead-preview-target='output']").text).to eq("3:30 PM")
    expect(ceremony.at_css("#rsvp_page_ceremony_time_lead_minutes_label").text).to eq("Ceremony – 3:30 PM")
    expect(ceremony.css("[data-shown-time]").map { |item| item["data-shown-time"] }).to eq([ "4:00 PM", "3:30 PM", "3:00 PM" ])
    expect(ceremony.at_css("[data-controller='ruby-ui--toggle-group']")["data-action"]).to include("click->time-lead-preview#show")

    reception = document.at_css("##{Views::RsvpPages::Setting.dom_id(:reception_time_lead_minutes)}")
    expect(reception.at_css("#rsvp_page_reception_time_lead_minutes_label").text).to eq("Reception")
    expect(reception.css("[data-shown-time]")).to be_empty

    patch rsvp_page_path, params: { rsvp_page: { ceremony_time_lead_minutes: "60" } }, as: :turbo_stream
    expect(Nokogiri::HTML(Nokogiri::HTML(response.body).at_css("template").inner_html).at_css("[data-time-lead-preview-target='output']").text).to eq("3:00 PM")
  end

  it "closes a month before the event once switched on, and saves the chosen date" do
    travel_to(Time.utc(2026, 12, 19))
    patch rsvp_page_path, params: { rsvp_page: { enabled: "1" } }, as: :turbo_stream
    expect(event.reload.rsvp_page.closes_on).to eq(Date.new(2027, 1, 20))
    expect(Nokogiri::HTML(Nokogiri::HTML(response.body).at_css("template").inner_html).at_css("#rsvp_page_closes_on")["value"]).to eq("2027-01-20")

    patch rsvp_page_path, params: { rsvp_page: { closes_on: "2027-02-01" } }, as: :turbo_stream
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
    expect(share_card.text).to include("Share this link with your guests", "Canva designs or a personalized website")
    expect(share_card.at_css("input[aria-label='RSVP link']")["value"]).to eq("http://www.example.com/rsvp/ana")
    expect(document.at_css("##{Views::RsvpPages::Form.dom_id} input[aria-label='RSVP link']")).to be_nil

    patch rsvp_page_path, params: { rsvp_page: { enabled: "0" } }, as: :turbo_stream
    patch rsvp_page_path, params: { rsvp_page: { slug: "ana-miguel" } }, as: :turbo_stream
    share_card_stream = Nokogiri::HTML(response.body).at_css("turbo-stream[target='#{Views::RsvpPages::ShareCard.dom_id}'] template")
    expect(Nokogiri::HTML(share_card_stream.inner_html).at_css("input[aria-label='RSVP link']")).to be_nil

    patch rsvp_page_path, params: { rsvp_page: { enabled: "1" } }, as: :turbo_stream
    expect(response.body).to include(%(target="#{Views::RsvpPages::ShareCard.dom_id}"), "http://www.example.com/rsvp/ana-miguel")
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
    expect(response.body).to include("has already been taken", "Let guests reply to your invitation online.")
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
