require "rails_helper"

RSpec.describe "Public RSVP page", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  before { travel_to(Time.utc(2026, 12, 1)) }
  after { travel_back }

  let(:account) { create(:account, time_zone: "Asia/Manila") }
  let(:event) do
    create(:event, :with_open_rsvp_page, account: account, title: "Ana & Miguel", event_date: Time.utc(2027, 2, 19, 16))
  end
  let!(:guest) { create(:guest, event: event, first_name: "Josefina", last_name: "O'Keefe", email: "private@example.com") }
  let(:token) { guest.rsvp_token }

  before { host! "www.lvh.me" }

  def document = Nokogiri::HTML(response.body)

  def result_names = document.css("##{Views::Rsvps::Search.results_dom_id} li [data-guest-name]").map { |item| item.text.squish }

  def result_lines
    document.css("##{Views::Rsvps::Search.results_dom_id} li").map do |item|
      item.css("span.block").map { |line| line.text.squish.downcase }
    end
  end

  describe "GET /rsvp/:slug" do
    it "shows the event and its venues without signing in" do
      venue = create(:event_venue, :booked, event: event, role: :ceremony, name: "San Agustin Church",
                     start_at: Time.utc(2027, 2, 20, 7), end_at: Time.utc(2027, 2, 20, 9))
      create(:address, addressable: venue, line1: "General Luna St", line2: nil, city: "Manila", state: nil, country: nil)
      create(:event_venue, :cancelled, event: event, role: :reception, name: "Cancelled Hall")

      get "/rsvp/ana-miguel-022027"

      expect(response).to have_http_status(:ok)
      expect(document.text).to include("Ana & Miguel", "Saturday, February 20, 2027", "San Agustin Church",
                                       "3:00 PM – 5:00 PM", "General Luna St, Manila")
      expect(document.text).not_to include("Cancelled Hall")
      expect(document.at_css('meta[name="robots"]')["content"]).to eq("noindex,nofollow")
      expect(result_names).to be_empty
    end

    it "shows each venue's start time earlier by the chosen lead, keeping the end time" do
      create(:event_venue, :booked, event: event, role: :ceremony, name: "San Agustin Church",
             start_at: Time.utc(2027, 2, 20, 7), end_at: Time.utc(2027, 2, 20, 9))
      create(:event_venue, :booked, event: event, role: :reception, name: "Manila Hotel",
             start_at: Time.utc(2027, 2, 20, 10), end_at: Time.utc(2027, 2, 20, 14))
      event.rsvp_page.update!(ceremony_time_lead_minutes: 30, reception_time_lead_minutes: 60)

      get rsvp_path(event.rsvp_page.slug)

      expect(document.text).to include("2:30 PM – 5:00 PM", "5:00 PM – 10:00 PM")
    end

    it "asks guests to reply by the closing date, then closes after it" do
      event.rsvp_page.update!(closes_on: Date.new(2027, 1, 20))

      travel_to(Time.find_zone("Asia/Manila").local(2027, 1, 20, 12))
      get rsvp_path(event.rsvp_page.slug)
      expect(response).to have_http_status(:ok)
      reply_by = document.at_css("section:has(turbo-frame#rsvp-panel) + p")
      expect(reply_by.text.strip).to eq("Please reply on or before Wednesday, January 20, 2027")
      expect(document.at_css("turbo-frame#rsvp-panel").text).not_to include("Please reply")
      expect(document.at_css("header").text).not_to include("Please reply")

      travel_to(Time.find_zone("Asia/Manila").local(2027, 1, 21, 0, 1))
      get rsvp_path(event.rsvp_page.slug)
      expect(response).to have_http_status(:not_found)

      patch rsvp_guest_path(event.rsvp_page.slug, guest.rsvp_token), params: { rsvp_reply: { rsvp_status: "attending" } }, as: :turbo_stream
      expect(response).to have_http_status(:not_found)
      expect(guest.reload).to be_rsvp_no_reply
    end

    it "hides venues that are not booked yet" do
      create(:event_venue, event: event, name: "Undecided Garden")

      get rsvp_path(event.rsvp_page.slug)

      expect(document.text).not_to include("Undecided Garden")
    end

    it "opens on older phones, unlike the rest of the app" do
      older_iphone = "Mozilla/5.0 (iPhone; CPU iPhone OS 16_7 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.6 Mobile/15E148 Safari/604.1"

      get rsvp_path(event.rsvp_page.slug), headers: { "User-Agent" => older_iphone }
      expect(response).to have_http_status(:ok)

      get edit_rsvp_guest_path(event.rsvp_page.slug, token), headers: { "User-Agent" => older_iphone }
      expect(response).to have_http_status(:ok)

      get new_user_session_path, headers: { "User-Agent" => older_iphone }
      expect(response).to have_http_status(:not_acceptable)
    end

    it "redirects the bare domain to www" do
      host! "lvh.me"
      get rsvp_path(event.rsvp_page.slug)
      expect(response).to redirect_to("http://www.lvh.me/rsvp/#{event.rsvp_page.slug}")
    end

    it "is not found when unknown or switched off" do
      get rsvp_path("unknown")
      expect(response).to have_http_status(:not_found)

      event.rsvp_page.update!(enabled: false)
      get rsvp_path(event.rsvp_page.slug)
      expect(response).to have_http_status(:not_found)
      expect(document.text).not_to include(event.title)
    end
  end

  describe "searching" do
    it "finds only this event's guests and exposes no contact details" do
      create(:guest, first_name: "Josefina", last_name: "Elsewhere")

      get rsvp_path(event.rsvp_page.slug), params: { q: "josefina" }

      expect(result_names).to eq([ "Josefina O'Keefe" ])
      expect(result_lines).to eq([ [ "josefina o'keefe", "1 seat" ] ])
      expect(response.body).not_to include("private@example.com")
    end

    it "matches each typed word, ignoring accents, middle names and stray spaces" do
      create(:guest, event: event, first_name: "Ana Marie ", last_name: "Reyes")
      create(:guest, event: event, first_name: "Jose", last_name: "PEÑA")

      { "ana reyes" => "Ana Marie Reyes", "marie reyes" => "Ana Marie Reyes", "jose pena" => "Jose PEÑA", "Peña José" => "Jose PEÑA" }.each do |query, name|
        get rsvp_path(event.rsvp_page.slug), params: { q: query }
        expect(result_names).to eq([ name ])
      end
    end

    it "shows the group only for guests who share a name" do
      family = create(:guest_group, event: event, name: "Reyes Family")
      friends = create(:guest_group, event: event, name: "College Friends")
      create(:guest, event: event, first_name: "Maria", last_name: "Santos", guest_group: family)
      create(:guest, event: event, first_name: "maria", last_name: "Santos ", guest_group: friends)
      create(:guest, event: event, first_name: "Maria", last_name: "Zamora", guest_group: family)

      get rsvp_path(event.rsvp_page.slug), params: { q: "maria" }

      expect(result_lines).to contain_exactly(
        [ "maria santos", "1 seat", "reyes family" ], [ "maria santos", "1 seat", "college friends" ], [ "maria zamora", "1 seat" ]
      )
    end

    it "does not offer a plus-one as someone who can reply" do
      guest.update!(allow_plus_one: true, plus_one_first_name: "Leandro", plus_one_last_name: "Cruz")

      get rsvp_path(event.rsvp_page.slug), params: { q: "leandro" }
      expect(result_names).to be_empty

      get edit_rsvp_guest_path(event.rsvp_page.slug, guest.plus_one.rsvp_token)
      expect(response).to redirect_to(rsvp_path(event.rsvp_page.slug))
    end

    it "counts every spelling of the link towards one rate limit" do
      keys = []
      allow(RsvpsController.cache_store).to receive(:increment) { |key, *| keys << key; 1 }

      [ event.rsvp_page.slug, event.rsvp_page.slug.upcase, event.rsvp_page.slug.sub("-", "--") ].each do |slug|
        get rsvp_path(slug), params: { q: "josefina" }
        expect(result_names).to be_present
      end

      expect(keys.size).to eq(3)
      expect(keys.uniq.size).to eq(1)
    end

    it "answers inside the results frame when the page is switched off" do
      event.rsvp_page.update!(enabled: false)
      get rsvp_path(event.rsvp_page.slug), params: { q: "josefina" }, headers: { "Turbo-Frame" => Views::Rsvps::Search.results_dom_id }

      expect(response).to have_http_status(:not_found)
      expect(document.at_css("turbo-frame##{Views::Rsvps::Search.results_dom_id}").text).to include("isn't available")
    end

    it "needs three characters and caps the results" do
      create_list(:guest, 6, event: event, first_name: "Josefina")

      get rsvp_path(event.rsvp_page.slug), params: { q: "jo" }
      expect(result_names).to be_empty

      get rsvp_path(event.rsvp_page.slug), params: { q: "jos" }
      expect(result_names.size).to eq(Guests::RsvpSearch::MAXIMUM_RESULTS)
    end
  end

  describe "GET /rsvp/:slug/guests/:token/edit" do
    it "shows how many seats are reserved, counting an allowed plus-one" do
      get edit_rsvp_guest_path(event.rsvp_page.slug, token)
      expect(document.at_css("##{Views::Rsvps::Form.dom_id}").text).to include("We reserve 1 seat for you")

      guest.update!(allow_plus_one: true)
      get edit_rsvp_guest_path(event.rsvp_page.slug, token)
      expect(document.at_css("##{Views::Rsvps::Form.dom_id}").text).to include("We reserve 2 seats for you")
    end

    it "asks for attendance with Attending and Not Attending buttons" do
      get edit_rsvp_guest_path(event.rsvp_page.slug, token)

      answers = document.css("label:has(input[name='rsvp_reply[rsvp_status]'])").map { |answer_label| answer_label.text.strip }
      expect(answers).to eq([ "Attending", "Not Attending" ])
      expect(document.at_css("#rsvp-reply-rsvp-status-question").text).to eq("See you on February 20, 2027?")
      expect(document.at_css("#rsvp-reply-rsvp-status-invitation").text)
        .to eq("Please let us know if you'll be celebrating with us on our special day.")

      event.update!(event_date: nil)
      get edit_rsvp_guest_path(event.rsvp_page.slug, token)
      expect(document.at_css("#rsvp-reply-rsvp-status-question").text).to eq("Will you celebrate with us?")
      expect(document.at_css("button[data-action='rsvp-answer#change']").text.strip).to eq("Change answer")
    end

    it "does not reveal the stored details" do
      guest.update!(phone: "+63 917 555 0000")

      get edit_rsvp_guest_path(event.rsvp_page.slug, token)

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("private@example.com", "917 555 0000")
      expect(document.css("input[type='radio'][checked]")).to be_empty
    end

    it "shows a thank-you instead of the form once the guest has replied, without revealing the answer" do
      guest.update!(rsvp_status: :declined)

      get edit_rsvp_guest_path(event.rsvp_page.slug, token)

      expect(response).to have_http_status(:ok)
      expect(document.at_css("##{Views::Rsvps::Form.dom_id}")).to be_nil
      expect(document.text).to include("Thank you, Josefina!", "We already have your RSVP.", "please let the couple know directly")
      expect(document.text).not_to include("not attending", "can't make it", "Reply for another guest")
    end

    it "only asks for an email when the page collects it, and never for a phone" do
      get edit_rsvp_guest_path(event.rsvp_page.slug, token)
      expect(document.css("[name='rsvp_reply[email]']").size).to eq(1)
      expect(document.css("[name='rsvp_reply[phone]']")).to be_empty

      event.rsvp_page.update!(collects_contact_details: false)
      get edit_rsvp_guest_path(event.rsvp_page.slug, token)
      expect(document.css("[name='rsvp_reply[email]'], [name='rsvp_reply[phone]']")).to be_empty
    end

    it "only asks about a plus-one when allowed" do
      get edit_rsvp_guest_path(event.rsvp_page.slug, token)
      expect(response.body).not_to include("rsvp_reply[plus_one_answer]")

      guest.update!(allow_plus_one: true)
      get edit_rsvp_guest_path(event.rsvp_page.slug, token)
      expect(response.body).to include("rsvp_reply[plus_one_answer]")
    end

    it "refuses raw ids, expired tokens and other events' guests" do
      expired_token = token
      other_token = create(:guest).rsvp_token

      [ guest.id, other_token ].each do |invalid_token|
        get edit_rsvp_guest_path(event.rsvp_page.slug, invalid_token)
        expect(response).to redirect_to(rsvp_path(event.rsvp_page.slug))
      end

      travel_to(2.days.from_now)
      get edit_rsvp_guest_path(event.rsvp_page.slug, expired_token)
      expect(response).to redirect_to(rsvp_path(event.rsvp_page.slug))
    end
  end

  describe "PATCH /rsvp/:slug/guests/:token" do
    it "saves the reply, confirms and toasts" do
      patch rsvp_guest_path(event.rsvp_page.slug, token), params: { rsvp_reply: { rsvp_status: "attending", email: "new@example.com" } }, as: :turbo_stream

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(%(target="#{Views::Rsvps::Panel.dom_id}"), 'action="toast"')
      expect(response.body).not_to include("Reply for another guest")
      expect(guest.reload).to have_attributes(rsvp_status: "attending", email: "new@example.com")
    end

    it "refuses a second reply for the same guest" do
      guest.update!(rsvp_status: :attending)

      patch rsvp_guest_path(event.rsvp_page.slug, token), params: { rsvp_reply: { rsvp_status: "declined" } }, as: :turbo_stream
      expect(response).to have_http_status(:conflict)
      expect(response.body).to include(%(target="#{Views::Rsvps::Panel.dom_id}"), "We already have your RSVP.", 'action="toast"')

      patch rsvp_guest_path(event.rsvp_page.slug, token), params: { rsvp_reply: { rsvp_status: "declined" } }
      expect(response).to have_http_status(:conflict)
      expect(guest.reload).to be_rsvp_attending
    end

    it "refuses a reply when another one lands first" do
      allow_any_instance_of(RsvpReply).to receive(:valid?).and_wrap_original do |original_method, *arguments|
        guest.update_column(:rsvp_status, Guest.rsvp_statuses[:declined]) if guest.reload.rsvp_no_reply?
        original_method.call(*arguments)
      end

      patch rsvp_guest_path(event.rsvp_page.slug, token), params: { rsvp_reply: { rsvp_status: "attending" } }, as: :turbo_stream

      expect(response).to have_http_status(:conflict)
      expect(guest.reload).to be_rsvp_declined
    end

    it "re-renders the form with errors over turbo stream and html without leaking stored details" do
      [ :turbo_stream, :html ].each do |format|
        patch rsvp_guest_path(event.rsvp_page.slug, token, format: format), params: { rsvp_reply: { rsvp_status: "", email: "" } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Please choose an answer")
        expect(response.body).not_to include("private@example.com")
      end
    end

    it "cannot change anything else about the guest" do
      patch rsvp_guest_path(event.rsvp_page.slug, token), params: { rsvp_reply: { rsvp_status: "attending", first_name: "Hacked", allow_plus_one: "1" } }

      expect(guest.reload).to have_attributes(first_name: "Josefina", allow_plus_one: false)
    end

    it "explains an expired form instead of silently dropping the reply" do
      expired_token = token

      travel_to(2.days.from_now)
      patch rsvp_guest_path(event.rsvp_page.slug, expired_token), params: { rsvp_reply: { rsvp_status: "attending" } }, as: :turbo_stream
      expect(response).to have_http_status(:not_found)
      expect(response.body).to include(Rsvps::GuestsController::EXPIRED_ALERT, 'action="toast"', %(target="#{Views::Rsvps::Panel.dom_id}"))

      get edit_rsvp_guest_path(event.rsvp_page.slug, expired_token), headers: { "Turbo-Frame" => Views::Rsvps::Panel.dom_id }
      expect(document.at_css("turbo-frame##{Views::Rsvps::Panel.dom_id}").text).to include(Rsvps::GuestsController::EXPIRED_ALERT)

      expect(guest.reload).to be_rsvp_no_reply
    end

    it "replaces the open form once the page is switched off" do
      event.rsvp_page.update!(enabled: false)
      patch rsvp_guest_path(event.rsvp_page.slug, token), params: { rsvp_reply: { rsvp_status: "attending" } }, as: :turbo_stream

      expect(response).to have_http_status(:not_found)
      expect(response.media_type).to eq("text/vnd.turbo-stream.html")
      expect(response.body).to include(%(target="#{Views::Rsvps::Panel.dom_id}"), "Please check the link on your invitation")
    end

    it "rejects replies once the page is switched off" do
      event.rsvp_page.update!(enabled: false)
      patch rsvp_guest_path(event.rsvp_page.slug, token), params: { rsvp_reply: { rsvp_status: "attending" } }

      expect(response).to have_http_status(:not_found)
      expect(guest.reload).to be_rsvp_no_reply
    end
  end
end
