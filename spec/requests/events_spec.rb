require 'rails_helper'

RSpec.describe "Events", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account) }
  let(:event) { create(:event, account: account) }

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  def count_queries
    count = 0
    subscription = ActiveSupport::Notifications.subscribe("sql.active_record") do |_, _, _, _, payload|
      count += 1 unless payload[:name].in?([ "SCHEMA", "TRANSACTION" ]) || payload[:cached]
    end
    yield
    count
  ensure
    ActiveSupport::Notifications.unsubscribe(subscription)
  end

  describe "GET /events/:id" do
    it "returns http success for owned event" do
      get event_path(event)
      expect(response).to have_http_status(:success)
    end

    it "puts each saved palette color's hex code in its tooltip" do
      event.update!(theme_colors: [ { name: "Butter Yellow", hex: "#FAE8A4" }, { name: "Olive Green", hex: "#708238" } ])

      get event_path(event)

      tooltips = Nokogiri::HTML(response.body).css("[data-controller='ruby-ui--tooltip']").filter_map do |tooltip|
        trigger = tooltip.at_css("[data-ruby-ui--tooltip-target=trigger]")
        content = tooltip.at_css("[data-ruby-ui--tooltip-target=content]")
        [ trigger.text.squish, content.text.squish ] if trigger && content
      end
      expect(tooltips).to include([ "Butter Yellow", "#FAE8A4" ], [ "Olive Green", "#708238" ])
    end

    it "links the attending count to the attending guests and the invited count to every guest" do
      create_list(:guest, 2, event: event, rsvp_status: :attending)
      create(:guest, event: event, rsvp_status: :declined)

      get event_path(event)

      guest_links = Nokogiri::HTML(response.body).css("[data-controller='ruby-ui--tooltip']").filter_map do |tooltip|
        link    = tooltip.at_css("[data-ruby-ui--tooltip-target=trigger] a")
        content = tooltip.at_css("[data-ruby-ui--tooltip-target=content]")
        [ content.text.squish, link.text.squish, link["href"] ] if link && content
      end
      expect(guest_links).to eq([
        [ "Attending", "2", guests_path(rsvp: "attending") ],
        [ "Invited", "3", guests_path ]
      ])
    end

    it "redirects to the events list for an event belonging to another account" do
      other_event = create(:event)
      get event_path(other_event)
      expect(response).to redirect_to(events_path)
    end

    it "keeps the overview query count flat as payment terms are added" do
      create(:event_venue, event: event, role: :ceremony, actual_cost: 50_000).tap do |venue|
        create(:payment_term, :after_booked, payable: venue)
      end
      create_list(:event_supplier, 2, :booked, event: event, actual_cost: 10_000).each do |supplier|
        create(:payment_term, payable: supplier)
      end

      get event_path(event)
      baseline = count_queries { get event_path(event) }

      create(:event_venue, event: event, role: :reception, actual_cost: 50_000).tap do |venue|
        create(:payment_term, :after_booked, payable: venue)
      end
      create_list(:event_supplier, 6, :booked, event: event, actual_cost: 10_000).each do |supplier|
        create_list(:payment_term, 2, payable: supplier).each do |payment_term|
          create(:remittance, payable: supplier, payment_term: payment_term, amount: 100)
        end
      end

      expect(count_queries { get event_path(event) }).to eq(baseline)
    end
  end

  describe "PATCH /events/:id" do
    it "updates the event and redirects" do
      patch event_path(event),
        params: {
          event: {
            title:             "Updated Name",
            theme_description: "Black tie\nCandlelit ballroom",
            hashtag:           "#SmithAndJones2026",
            theme_colors:      [ "", { name: "Navy Blue", hex: "#1F2A44" }, { name: "Gold", hex: "#d4af37" } ]
          }
        }
      expect(response).to redirect_to(event_path(event))
      expect(event.reload.title).to eq("Updated Name")
      expect(event.theme_description).to eq("Black tie\nCandlelit ballroom")
      expect(event.theme_colors).to eq([ { "name" => "Navy Blue", "hex" => "#1F2A44" }, { "name" => "Gold", "hex" => "#D4AF37" } ])
      expect(event.hashtag).to eq("#SmithAndJones2026")
    end

    it "clears the palette when only the blank sentinel is submitted" do
      event.update!(theme_colors: [ { name: "Gold", hex: "#D4AF37" } ])

      patch event_path(event), params: { event: { theme_colors: [ "" ] } }

      expect(event.reload.theme_colors).to eq([])
    end

    it "rejects an invalid theme color" do
      patch event_path(event), params: { event: { theme_colors: [ "", { name: "Bad", hex: "not-a-color" } ] } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(event.reload.theme_colors).to eq([])
    end

    it "never echoes a rejected hex into a swatch style" do
      patch event_path(event),
        params:  { event: { theme_colors: [ "", { name: "Bad", hex: "#000;background-image:url(x)" } ] } },
        headers: { "Accept" => "text/vnd.turbo-stream.html" }

      expect(response).to have_http_status(:unprocessable_content)
      templates = Nokogiri::HTML(response.body).css("template")
      fragments = templates.map { |template| Nokogiri::HTML.fragment(template.inner_html) }
      fragments += fragments.flat_map { |fragment| fragment.css("template").map { |template| Nokogiri::HTML.fragment(template.inner_html) } }
      styles = fragments.flat_map { |fragment| fragment.css("[style]").map { |element| element["style"] } }
      expect(styles).to include("background-color: #{ThemeColor::UNKNOWN_SWATCH_HEX}")
      expect(styles.join).not_to include("BACKGROUND-IMAGE")
    end

    it "re-renders edit on invalid params" do
      patch event_path(event), params: { event: { title: "" } }
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe "as a non-owner member with full access" do
    let(:member) { create(:user) }

    before do
      event
      account.account_users.create!(user: member, access_level: :full)
      sign_in member
      post account_session_path, params: { account_id: account.id }
    end

    it "shows the edit button on the event page" do
      get event_path(event)

      expect(response.body).to include(edit_event_path(event))
    end

    it "serves the edit sheet panel" do
      get edit_event_path(event), headers: { "Turbo-Frame" => Views::Events::Form.frame_id(event) }

      expect(response).to have_http_status(:success)
    end

    it "updates the event" do
      patch event_path(event), params: { event: { title: "Renamed" } }

      expect(response).to redirect_to(event_path(event))
      expect(event.reload.title).to eq("Renamed")
    end
  end

  describe "as a non-owner member with limited access" do
    let(:member) { create(:user) }

    before do
      event
      account.account_users.create!(user: member, access_level: :limited)
      sign_in member
      post account_session_path, params: { account_id: account.id }
    end

    it "hides the edit button on the event page" do
      get event_path(event)

      expect(response.body).not_to include(edit_event_path(event))
    end

    it "refuses the edit sheet panel" do
      get edit_event_path(event), headers: { "Turbo-Frame" => Views::Events::Form.frame_id(event) }

      expect(response).to have_http_status(:redirect)
      expect(response.body).not_to include(Views::Events::Form.dom_id(event))
    end

    it "is forbidden and does not update the event" do
      patch event_path(event), params: { event: { title: "Hacked" } }

      expect(response).to redirect_to(event_path(event))
      expect(event.reload.title).not_to eq("Hacked")
    end

    it "responds forbidden over turbo stream" do
      patch event_path(event), params: { event: { title: "Hacked" } }, as: :turbo_stream

      expect(response).to have_http_status(:forbidden)
      expect(event.reload.title).not_to eq("Hacked")
    end
  end
end
