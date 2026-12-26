require 'rails_helper'

RSpec.describe "Guests", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account) }
  let!(:event) { create(:event, account: account) }
  let(:guest) { create(:guest, event: event) }

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "PATCH /guests/:id (rsvp control)" do
    it "marks the guest as attending" do
      patch guest_path(guest), params: { guest: { rsvp_status: "attending" } }
      expect(guest.reload.rsvp_status).to eq("attending")
      expect(guest.rsvp_at).to be_present
    end

    it "marks the guest as declined" do
      patch guest_path(guest), params: { guest: { rsvp_status: "declined" } }
      expect(guest.reload.rsvp_status).to eq("declined")
    end

    it "takes the reply back" do
      guest.update!(rsvp_status: :attending)
      patch guest_path(guest), params: { guest: { rsvp_status: "no_reply" } }
      expect(guest.reload.rsvp_status).to eq("no_reply")
      expect(guest.rsvp_at).to be_nil
    end

    it "ignores an unknown status instead of erroring" do
      patch guest_path(guest), params: { guest: { rsvp_status: "maybe" } }
      expect(response).to have_http_status(:redirect)
      expect(guest.reload.rsvp_status).to eq("no_reply")
    end

    it "leaves the other attributes untouched" do
      patch guest_path(guest), params: { guest: { rsvp_status: "attending" } }
      expect(guest.reload.first_name).to be_present
      expect(guest.last_name).to be_present
    end

    it "re-renders the row and every filter count" do
      patch guest_path(guest), params: { guest: { rsvp_status: "attending" } }, as: :turbo_stream
      expect(response.body).to include("guest-row-#{guest.id}")
      expect(response.body).to include("guest-count-all", "guest-count-attending",
                                       "guest-count-declined", "guest-count-no_reply")
    end
  end

  describe "PATCH /guests/:id (priority picker)" do
    it "defaults a new guest to high priority" do
      expect(guest.priority_level).to eq(3)
    end

    it "sets the priority level" do
      patch guest_path(guest), params: { guest: { priority_level: "1" } }
      expect(guest.reload.priority_level).to eq(1)
    end

    it "clears the priority level" do
      guest.update!(priority_level: 2)
      patch guest_path(guest), params: { guest: { priority_level: "" } }
      expect(guest.reload.priority_level).to be_nil
    end

    it "ignores a level outside the picker range instead of erroring" do
      guest.update!(priority_level: 2)
      patch guest_path(guest), params: { guest: { priority_level: "4" } }
      expect(response).to have_http_status(:redirect)
      expect(guest.reload.priority_level).to eq(2)
    end

    it "ignores a non-numeric level" do
      guest.update!(priority_level: 2)
      patch guest_path(guest), params: { guest: { priority_level: "urgent" } }
      expect(guest.reload.priority_level).to eq(2)
    end

    it "replaces only the priority cells, without a toast" do
      patch guest_path(guest), params: { guest: { priority_level: "2" } }, as: :turbo_stream
      targets = Nokogiri::HTML(response.body).css("turbo-stream").map { |stream| [ stream["action"], stream["target"] ] }

      expect(targets).to contain_exactly(
        [ "replace", Views::Guests::Priority.dom_id(guest, "desktop") ],
        [ "replace", Views::Guests::Priority.dom_id(guest, "mobile") ]
      )
    end

    it "still re-renders the row and toasts when the guest is edited from the sheet" do
      patch guest_path(guest), params: { guest: { first_name: "Bea", priority_level: "2" } }, as: :turbo_stream
      expect(response.body).to include(Views::Guests::Row.dom_id(guest), 'action="toast"')
    end

    it "ignores the priority level at create time" do
      post guests_path, params: { guest: { first_name: "Bob", last_name: "Jones", priority_level: "1" } }
      expect(event.guests.last.priority_level).to eq(3)
    end
  end

  describe "GET /guests (priority picker)" do
    it "marks the current level as pressed and lets it be cleared" do
      guest.update!(priority_level: 2)
      get guests_path
      picker = Nokogiri::HTML(response.body).at_css("##{Views::Guests::Priority.dom_id(guest, "desktop")}")

      buttons = picker.css("button[name='guest[priority_level]']")
      expect(buttons.map { |button| [ button["aria-label"], button["aria-pressed"], button["value"] ] })
        .to eq([ [ "Low", "false", "1" ], [ "Mid", "true", "" ], [ "High", "false", "3" ] ])
    end

    it "colours the filled bars by level" do
      Views::Guests::Priority::LEVEL_FILL_CLASSES.each do |level, fill_class|
        guest.update!(priority_level: level)
        get guests_path
        picker = Nokogiri::HTML(response.body).at_css("##{Views::Guests::Priority.dom_id(guest, "desktop")}")

        expect(picker.css("button > span").select { |bar| bar["class"].split.include?(fill_class) }.size).to eq(level)
      end
    end

    it "shows a read-only meter to limited-access members" do
      guest.update!(priority_level: 3)
      coordinator = create(:user)
      account.account_users.create!(user: coordinator, role: :coordinator, access_level: :limited)
      sign_in coordinator
      post account_session_path, params: { account_id: account.id }

      get guests_path
      picker = Nokogiri::HTML(response.body).at_css("##{Views::Guests::Priority.dom_id(guest, "desktop")}")

      expect(picker.css("button")).to be_empty
      expect(picker.at_css("[role=img]")["aria-label"]).to eq("Priority: High")
      expect(picker.text).to include("Priority: High")
    end
  end

  describe "POST /guests" do
    it "ignores entourage tags sent with a new guest" do
      best_man = event.entourage_tags.find_by!(name: "Best Man")

      post guests_path, params: { guest: { first_name: "Bob", last_name: "Jones", entourage_tag_ids: [ best_man.id ] } }

      expect(event.guests.last.entourage_tags).to be_empty
    end

    it "ignores rsvp status at create time" do
      post guests_path, params: { guest: { first_name: "Bob", last_name: "Jones", rsvp_status: "attending" } }
      expect(event.guests.last.rsvp_status).to eq("no_reply")
    end
  end

  describe "plus one" do
    def plus_one_row_ids
      Nokogiri::HTML(response.body).css("tr[id^='guest-plus-one-row-']").map { |row| row["id"] }
    end

    it "defaults to no plus one" do
      post guests_path, params: { guest: { first_name: "Bob", last_name: "Jones" } }
      expect(event.guests.last.allow_plus_one).to be(false)
    end

    it "allows a plus one at create time" do
      post guests_path, params: { guest: { first_name: "Bob", last_name: "Jones", allow_plus_one: "1" } }
      expect(event.guests.last.allow_plus_one).to be(true)
    end

    it "toggles the plus one on update" do
      patch guest_path(guest), params: { guest: { allow_plus_one: "1" } }
      expect(guest.reload.allow_plus_one).to be(true)

      patch guest_path(guest), params: { guest: { allow_plus_one: "0" } }
      expect(guest.reload.allow_plus_one).to be(false)
    end

    it "keeps the plus one when the rsvp control submits" do
      guest.update!(allow_plus_one: true)
      patch guest_path(guest), params: { guest: { rsvp_status: "attending" } }
      expect(guest.reload.allow_plus_one).to be(true)
    end

    it "renders a placeholder row only under guests with a plus one" do
      with_plus_one = create(:guest, event: event, allow_plus_one: true)
      create(:guest, event: event)

      get guests_path

      expect(plus_one_row_ids).to eq([ Views::Guests::Row.plus_one_dom_id(with_plus_one) ])
    end

    it "places the placeholder row directly after its guest" do
      with_plus_one = create(:guest, event: event, allow_plus_one: true)

      get guests_path

      guest_row = Nokogiri::HTML(response.body).at_css("##{Views::Guests::Row.dom_id(with_plus_one)}")
      expect(guest_row.next_element["id"]).to eq(Views::Guests::Row.plus_one_dom_id(with_plus_one))
    end

    it "labels the guest and their placeholder row" do
      with_plus_one = create(:guest, event: event, allow_plus_one: true)
      without_plus_one = create(:guest, event: event)

      get guests_path

      document = Nokogiri::HTML(response.body)
      guest_row = document.at_css("##{Views::Guests::Row.dom_id(with_plus_one)}")
      plus_one_row = document.at_css("##{Views::Guests::Row.plus_one_dom_id(with_plus_one)}")
      expect(guest_row.at_css("[aria-label='Has a plus one']").text).to eq("+1")
      expect(guest_row.text).to include("Plus one: No reply yet")
      expect(plus_one_row.css("[role='img']").map { |icon| icon["aria-label"] }).to eq([ "Plus one" ])
      expect(plus_one_row.css("td").map { |cell| cell.text.squish }.reject(&:empty?)).to eq([ "Plus one of #{with_plus_one.full_name}" ])
      expect(document.at_css("##{Views::Guests::Row.dom_id(without_plus_one)} [aria-label='Has a plus one']")).to be_nil
    end

    it "adds the plus ones to the All count" do
      create_list(:guest, 2, event: event, allow_plus_one: true)
      create(:guest, event: event)

      get guests_path

      all_count = Nokogiri::HTML(response.body).at_css("##{Views::Guests::RsvpCount.dom_id("all")}")
      expect(all_count.text).to eq("5")
      expect(all_count["title"]).to eq("3 guests + 2 plus ones")
    end

    it "keeps the plus ones out of the RSVP filter counts" do
      create(:guest, :attending, event: event, allow_plus_one: true)

      get guests_path

      attending_count = Nokogiri::HTML(response.body).at_css("##{Views::Guests::RsvpCount.dom_id("attending")}")
      expect(attending_count.text).to eq("1")
    end

    it "adds only named plus ones of attending guests to the Attending count" do
      named = { allow_plus_one: true, plus_one_first_name: "Leo", plus_one_last_name: "Cruz" }
      create(:guest, :attending, event: event, **named)
      create(:guest, :attending, event: event, allow_plus_one: true)
      create(:guest, :declined, event: event, **named)

      get guests_path

      attending_count = Nokogiri::HTML(response.body).at_css("##{Views::Guests::RsvpCount.dom_id("attending")}")
      expect(attending_count.text).to eq("3")
    end

    it "refreshes the Attending count when the guest of a named plus one is marked attending" do
      guest.update!(allow_plus_one: true, plus_one_first_name: "Leo", plus_one_last_name: "Cruz")

      { "attending" => "2", "declined" => "0" }.each do |status, count|
        patch guest_path(guest), params: { guest: { rsvp_status: status } }, as: :turbo_stream

        stream = Nokogiri::HTML(response.body).at_css("turbo-stream[target='#{Views::Guests::RsvpCount.dom_id("attending")}']")
        expect(Nokogiri::HTML(stream.at_css("template").inner_html).text.squish).to eq(count)
        expect(response.body).to include("Plus one: #{status.humanize}")
      end
    end

    it "shows the plus one's name and answer once known" do
      with_plus_one = create(:guest, :attending, event: event, allow_plus_one: true, plus_one_first_name: "Leo",
                             plus_one_last_name: "Cruz")

      get guests_path

      plus_one_row = Nokogiri::HTML(response.body).at_css("##{Views::Guests::Row.plus_one_dom_id(with_plus_one)}")
      expect(plus_one_row.text).to include("Leo Cruz")
      expect(plus_one_row.at_css("button[aria-pressed='true']")["aria-label"]).to eq("Attending")
    end

    it "does not overwrite a reply that arrived while the form was open" do
      loaded_version = Views::Guests::Form.version(guest)
      guest.update!(email: "bea@example.com", updated_at: 1.minute.from_now)

      patch guest_path(guest), params: { loaded_version: loaded_version, guest: { email: "", first_name: "Bea" } }, as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("bea@example.com", GuestsController::STALE_EDIT_ALERT)
      expect(guest.reload.email).to eq("bea@example.com")

      patch guest_path(guest), params: { loaded_version: Views::Guests::Form.version(guest), guest: { first_name: "Bea" } }
      expect(guest.reload.first_name).to eq("Bea")
    end

    it "saves contact details from the form but leaves naming the plus one to the guest" do
      patch guest_path(guest), params: { guest: {
        email: "bea@example.com", phone: "+63 917 123 4567", allow_plus_one: "1",
        plus_one_first_name: "Leo", plus_one_last_name: "Cruz"
      } }

      expect(guest.reload).to have_attributes(email: "bea@example.com", phone: "+63 917 123 4567",
                                              allow_plus_one: true, plus_one: nil)
    end

    it "never lists, counts or opens a plus one as an invited guest" do
      guest.update!(allow_plus_one: true, rsvp_status: :attending,
                    plus_one_first_name: "Leo", plus_one_last_name: "Cruz")

      get guests_path

      document = Nokogiri::HTML(response.body)
      expect(document.css("[data-id]").map { |row| row["data-id"] }).to eq([ guest.id.to_s ])
      expect(document.at_css("##{Views::Guests::RsvpCount.dom_id("all")}").text).to eq("2")
      expect(document.at_css("##{Views::Guests::RsvpCount.dom_id("attending")}").text).to eq("2")

      delete guest_path(guest.plus_one)
      expect(guest.reload.plus_one).to be_present
    end

    it "does not offer plus one name fields in the form" do
      guest.update!(allow_plus_one: true, plus_one_first_name: "Leo", plus_one_last_name: "Cruz")

      get edit_guest_path(guest), headers: { "Turbo-Frame" => Views::Guests::Form.frame_id(guest) }

      expect(response).to have_http_status(:ok)
      expect(Nokogiri::HTML(response.body).css("[name^='guest[plus_one']")).to be_empty
      expect(Nokogiri::HTML(response.body).at_css("[name='guest[allow_plus_one]']")).to be_present
    end

    it "tucks email and phone into an Additional Details section below the plus one switch" do
      frame_headers = { "Turbo-Frame" => Views::Guests::Form.frame_id(guest) }

      get edit_guest_path(guest), headers: frame_headers
      form = Nokogiri::HTML(response.body).at_css("form")
      details = form.at_css("details")
      expect(details.at_css("summary").text.squish).to eq("Additional Details")
      expect(details.css("[name='guest[email]'], [name='guest[phone]']").size).to eq(2)
      expect(form.css("#guest_allow_plus_one, details").map(&:name)).to eq(%w[input details])
      expect(details["open"]).to be_nil

      guest.update!(phone: "+63 917 123 4567")
      get edit_guest_path(guest), headers: frame_headers
      expect(Nokogiri::HTML(response.body).at_css("form details").key?("open")).to be(true)
    end

    it "keeps the plus one the guest named when the guest is edited" do
      guest.update!(allow_plus_one: true, plus_one_first_name: "Leo", plus_one_last_name: "Cruz")

      patch guest_path(guest), params: { loaded_version: Views::Guests::Form.version(guest), guest: { first_name: "Bea", allow_plus_one: "1" } }

      expect(guest.reload).to have_attributes(first_name: "Bea", plus_one_full_name: "Leo Cruz")
    end

    it "refuses a stale edit after only the plus one was renamed" do
      guest.update!(allow_plus_one: true, plus_one_first_name: "Leo", plus_one_last_name: "Cruz")
      loaded_version = Views::Guests::Form.version(guest)
      guest.plus_one.update!(first_name: "Mia", updated_at: 1.minute.from_now)

      patch guest_path(guest), params: { loaded_version: loaded_version, guest: { allow_plus_one: "0" } }, as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
      expect(guest.reload.plus_one_first_name).to eq("Mia")
    end

    it "shows a bare All count when nobody has a plus one" do
      create(:guest, event: event)

      get guests_path

      expect(Nokogiri::HTML(response.body).at_css("##{Views::Guests::RsvpCount.dom_id("all")}").text).to eq("1")
    end

    it "refreshes the All count when a plus one is toggled" do
      patch guest_path(guest), params: { guest: { allow_plus_one: "1" } }, as: :turbo_stream

      stream = Nokogiri::HTML(response.body).at_css("turbo-stream[action='replace'][target='#{Views::Guests::RsvpCount.dom_id("all")}']")
      expect(Nokogiri::HTML(stream.at_css("template").inner_html).text.squish).to eq("2")
    end

    it "drops the border between a guest and their plus one" do
      with_plus_one = create(:guest, event: event, allow_plus_one: true)
      without_plus_one = create(:guest, event: event)

      get guests_path

      document = Nokogiri::HTML(response.body)
      expect(document.at_css("##{Views::Guests::Row.dom_id(with_plus_one)}")["class"].split).to include("border-b-0")
      expect(document.at_css("##{Views::Guests::Row.dom_id(without_plus_one)}")["class"].split).to include("border-b")
    end

    it "clears the old placeholder before replacing the row on update" do
      guest.update!(allow_plus_one: true)

      patch guest_path(guest), params: { guest: { allow_plus_one: "0" } }, as: :turbo_stream

      document = Nokogiri::HTML(response.body)
      removal = document.at_css("turbo-stream[action='remove'][target='#{Views::Guests::Row.plus_one_dom_id(guest)}']")
      expect(removal).to be_present
      expect(response.body).not_to include("id=\"#{Views::Guests::Row.plus_one_dom_id(guest)}\"")
    end

    it "removes the placeholder with the guest" do
      guest.update!(allow_plus_one: true)

      delete guest_path(guest), as: :turbo_stream

      document = Nokogiri::HTML(response.body)
      expect(document.at_css("turbo-stream[action='remove'][target='#{Views::Guests::Row.plus_one_dom_id(guest)}']")).to be_present
    end

    it "renders the switch on the form" do
      guest.update!(allow_plus_one: true)

      get edit_guest_path(guest), headers: { "Turbo-Frame" => Views::Guests::Form.frame_id(guest) }

      switch = Nokogiri::HTML(response.body).at_css("input[type='checkbox'][name='guest[allow_plus_one]']")
      expect(switch["checked"]).to be_present
    end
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

  describe "GET /guests" do
    let!(:attending_guest) { create(:guest, :attending, event: event, first_name: "Ada", last_name: "Attending") }
    let!(:declined_guest) { create(:guest, :declined, event: event, first_name: "Sam", last_name: "Declined") }
    let!(:silent_guest) { create(:guest, event: event, first_name: "Pat", last_name: "Silent") }

    def listed_row_ids
      Nokogiri::HTML(response.body).css("tbody tr[id^='guest-row-']").map { |row| row["id"] }
    end

    def row_ids_for(*guests)
      guests.map { |listed_guest| Views::Guests::Row.dom_id(listed_guest) }
    end

    it "lists every guest by default" do
      get guests_path
      expect(listed_row_ids).to match_array(row_ids_for(attending_guest, declined_guest, silent_guest))
    end

    describe "search" do
      def document = Nokogiri::HTML(response.body)

      it "lists only guests whose first or last name matches, ignoring case" do
        get guests_path(q: "sIlEnT")
        expect(listed_row_ids).to match_array(row_ids_for(silent_guest))

        get guests_path(q: "ada")
        expect(listed_row_ids).to match_array(row_ids_for(attending_guest))
      end

      it "combines the search with the RSVP filter" do
        get guests_path(q: "i", rsvp: "declined")

        expect(listed_row_ids).to match_array(row_ids_for(declined_guest))
      end

      it "shows a search empty state when nothing matches" do
        get guests_path(q: "zzz-no-match")

        expect(listed_row_ids).to be_empty
        expect(document.at_css("##{Views::Guests::EmptyRow.dom_id}").text).to include("No guests match your search.")
      end

      it "prefills the search box and keeps the search in the filter and sort links" do
        get guests_path(q: "Silent")

        search_input = document.at_css("input##{Views::Guests::Index.search_input_dom_id}")
        expect(search_input["value"]).to eq("Silent")
        expect(search_input["data-turbo-permanent"]).not_to be_nil
        filter_queries = document.css("a[href*='rsvp=attending']").map { |link| Rack::Utils.parse_query(URI(link["href"]).query) }
        expect(filter_queries).to all(include("q" => "Silent"))
        expect(filter_queries).not_to be_empty
      end

      it "lists every guest when the search is blank" do
        get guests_path(q: "   ")

        expect(listed_row_ids).to match_array(row_ids_for(attending_guest, declined_guest, silent_guest))
      end
    end

    describe "entourage tag badges" do
      let(:best_man) { event.entourage_tags.find_by!(name: "Best Man") }

      def tag_badge
        Nokogiri::HTML(response.body)
          .css("turbo-frame##{Views::Guests::EntourageTagsForm.frame_id(attending_guest, 'desktop')} [data-slot='badge']")
          .find { |badge| badge.text == "Best Man" }
      end

      before { attending_guest.update!(entourage_tags: [ best_man ]) }

      it "shows an uncolored tag in the default sky badge" do
        get guests_path

        expect(tag_badge["class"]).to include("text-sky-500")
        expect(tag_badge["style"]).to be_nil
      end

      it "shows a colored tag in its theme color" do
        event.update!(theme_colors: [ { name: "Ivory", hex: "#FFFFF0" } ])
        best_man.update!(color: "#FFFFF0")

        get guests_path

        expect(tag_badge["style"]).to eq("background-color: #FFFFF0; color: #{ThemeColor::DARK_TEXT_HEX}")
      end
    end

    it "filters down to guests who are attending" do
      get guests_path(rsvp: "attending")
      expect(listed_row_ids).to eq(row_ids_for(attending_guest))
    end

    it "filters down to guests who declined" do
      get guests_path(rsvp: "declined")
      expect(listed_row_ids).to eq(row_ids_for(declined_guest))
    end

    it "filters down to guests who have not replied" do
      get guests_path(rsvp: "no_reply")
      expect(listed_row_ids).to eq(row_ids_for(silent_guest))
    end

    it "falls back to all guests for an unknown filter" do
      get guests_path(rsvp: "bogus")
      expect(listed_row_ids).to match_array(row_ids_for(attending_guest, declined_guest, silent_guest))
    end

    it "shows a count on each filter" do
      get guests_path
      doc = Nokogiri::HTML(response.body)

      expect(doc.at_css("#guest-count-all").text).to eq("3")
      expect(doc.at_css("#guest-count-attending").text).to eq("1")
      expect(doc.at_css("#guest-count-declined").text).to eq("1")
      expect(doc.at_css("#guest-count-no_reply").text).to eq("1")
    end

    it "shows the active filter and its count on the dropdown trigger" do
      get guests_path(rsvp: "declined")
      doc = Nokogiri::HTML(response.body)
      count = doc.at_css("##{Views::Guests::RsvpCount.dom_id("declined", "trigger")}")

      expect(count.text).to eq("1")
      expect(count.ancestors("button").first.text).to include("Declined")
      expect(doc.css("a[role='menuitem'][aria-current='true']").map { |link| link["href"] }).to include(guests_path(rsvp: "declined"))
    end

    it "keeps each rsvp filter count colored when it drops to zero" do
      event.guests.destroy_all

      get guests_path
      doc = Nokogiri::HTML(response.body)

      expect(doc.at_css("#guest-count-attending")["class"]).to include("text-success")
      expect(doc.at_css("#guest-count-declined")["class"]).to include("text-destructive")
      expect(doc.at_css("#guest-count-no_reply")["class"]).to include("text-warning")
      expect(doc.at_css("#guest-count-all")["class"]).to include("text-muted-foreground")
    end

    it "keeps the counts unfiltered while filtering the table" do
      get guests_path(rsvp: "attending")
      doc = Nokogiri::HTML(response.body)

      expect(doc.at_css("#guest-count-all").text).to eq("3")
      expect(doc.css("tbody tr").size).to eq(1)
    end

    # The RSVP column, the header, and the empty-row colspan have to move together.
    it "renders an rsvp control that lines up with the header" do
      get guests_path
      doc = Nokogiri::HTML(response.body)

      expect(doc.css("thead tr th").size).to eq(10)
      expect(doc.css("tbody tr").map { |tr| tr.css("td").size }).to all(eq(10))

      buttons = doc.css("tbody tr:first-child td button[name='guest[rsvp_status]']")
      expect(buttons.map { |b| b["value"] }).to eq(%w[attending declined no_reply])
    end

    describe "rsvp tooltips" do
      def tooltip_for(guest, status)
        doc = Nokogiri::HTML(response.body)
        button = doc.at_css("#guest-row-#{guest.id} button[value=#{status}]")
        button.ancestors("div[data-controller='ruby-ui--tooltip']").first
          .at_css("[data-slot='tooltip-content']").text.squish
      end

      it "states the current answer and when it was given" do
        get guests_path
        expect(tooltip_for(attending_guest, "attending"))
          .to match(/\AAttendingReplied \w{3} \d{1,2}, \d{4}.*(PHT|UTC)\z/)
      end

      it "offers the action on the options not currently chosen" do
        get guests_path
        expect(tooltip_for(attending_guest, "declined")).to eq("Mark as declined")
        expect(tooltip_for(attending_guest, "no_reply")).to eq("Clear reply")
      end

      it "says no reply yet without a date when the guest has not answered" do
        get guests_path
        expect(tooltip_for(silent_guest, "no_reply")).to eq("No reply yet")
        expect(tooltip_for(silent_guest, "attending")).to eq("Mark as attending")
      end
    end

    it "marks the active rsvp button as pressed" do
      get guests_path
      doc = Nokogiri::HTML(response.body)
      row = doc.at_css("#guest-row-#{attending_guest.id}")

      pressed = row.css("button[name='guest[rsvp_status]'][aria-pressed=true]")
      expect(pressed.size).to eq(1)
      expect(pressed.first["value"]).to eq("attending")
    end

    it "omits the reply date from the mobile guest details" do
      get guests_path
      details = Nokogiri::HTML(response.body).css("#guest-row-#{attending_guest.id} td")[2]

      expect(details.css("div.text-muted-foreground").map(&:text)).not_to include(a_string_matching(/Attending ·/))
    end

    it "groups the mobile row actions in a menu" do
      get guests_path
      row = Nokogiri::HTML(response.body).at_css("#guest-row-#{attending_guest.id}")

      menu = row.at_css("[data-controller='ruby-ui--dropdown-menu']")
      expect(menu.at_css("button[aria-label='Actions']")).to be_present
      expect(menu.css("[role=menuitem]").map { |item| item.text.squish }).to eq(%w[Edit Delete])
      expect(menu.css("[role=menuitem]").map { |item| item["data-ruby-ui--dropdown-menu-target"] }).to all(eq("menuItem"))
      expect(JSON.parse(menu["data-ruby-ui--dropdown-menu-options-value"])).to include("strategy" => "fixed")
    end

    it "renders each row's edit sheet and delete dialog once for both layouts" do
      get guests_path
      row = Nokogiri::HTML(response.body).at_css("#guest-row-#{attending_guest.id}")

      expect(row.css("[data-controller='ruby-ui--sheet']").size).to eq(1)
      expect(row.css("[role=alertdialog]").size).to eq(1)
      expect(row.css("[aria-label='Edit'], [role=menuitem]").map { |trigger| trigger.text.squish.presence || trigger["aria-label"] })
        .to eq(%w[Edit Edit Delete])
    end

    it "offers a sort menu for the compact layout" do
      get guests_path(sort: "last_name", direction: "asc")
      menu = Nokogiri::HTML(response.body).at_css("[aria-label='Sort guests']")
        .ancestors("[data-controller='ruby-ui--dropdown-menu']").first

      items = menu.css("a[role=menuitem]")
      expect(items.map { |item| item.text.squish.sub(/ sorted.*/, "") })
        .to eq([ "First Name", "Last Name", "Age Group", "Guest Of", "Category", "Tags", "Priority" ])
      expect(items.select { |item| item["aria-current"] == "true" }.map { |item| item["href"] })
        .to eq([ guests_path(sort: "last_name", direction: "desc") ])
    end

    it "spans the full width on the empty state" do
      event.guests.destroy_all
      get guests_path
      doc = Nokogiri::HTML(response.body)

      expect(doc.at_css("#guests-empty-row td")["colspan"]).to eq("10")

      get guests_path(sort: "first_name", direction: "asc")
      expect(Nokogiri::HTML(response.body).at_css("#guests-empty-row td")["colspan"]).to eq("10")
    end
  end

  describe "GET /guests — sorting" do
    let(:family)    { event.guest_categories.find_by!(name: "Family") }
    let(:workmates) { event.guest_categories.find_by!(name: "Workmates") }

    let!(:oldest) do
      create(:guest, event: event, first_name: "Zoe", last_name: "Abbott",
                     age_group: :child, guest_of: :groom, guest_category: workmates,
                     rsvp_status: :attending, created_at: 3.days.ago)
    end
    let!(:middle) do
      create(:guest, event: event, first_name: "Adam", last_name: "Mercer",
                     age_group: :adult, guest_of: :bride, guest_category: family,
                     rsvp_status: :declined, created_at: 2.days.ago)
    end
    let!(:newest) do
      create(:guest, event: event, first_name: "Mia", last_name: "Zhao",
                     age_group: nil, guest_of: nil, guest_category: nil,
                     rsvp_status: :attending, created_at: 1.day.ago)
    end

    it "shows the guest category as a badge in both layouts" do
      get guests_path
      doc = Nokogiri::HTML(response.body)
      badge_texts = ->(cell) { cell.css("[data-slot='badge']").map { |badge| badge.text.squish } }

      middle_cells = doc.css("##{Views::Guests::Row.dom_id(middle)} td")
      expect(badge_texts.call(middle_cells[2])).to eq([ "Adult", "Bride", "Family" ])
      expect(badge_texts.call(middle_cells[6])).to eq([ "Family" ])

      newest_cells = doc.css("##{Views::Guests::Row.dom_id(newest)} td")
      expect(badge_texts.call(newest_cells[2])).to be_empty
      expect(badge_texts.call(newest_cells[6])).to be_empty
    end

    def expect_order(*names)
      guests_by_name = [ oldest, middle, newest ].flat_map { |guest| [ [ guest.first_name, guest ], [ guest.last_name, guest ] ] }.to_h
      expected_row_ids = names.map { |name| Views::Guests::Row.dom_id(guests_by_name.fetch(name)) }
      listed_row_ids = Nokogiri::HTML(response.body).css("tbody tr[id^='guest-row-']").map { |row| row["id"] }

      expect(listed_row_ids).to eq(expected_row_ids)
    end

    it "defaults to newest first" do
      get guests_path
      expect_order("Mia", "Adam", "Zoe")
    end

    it "sorts by first name ascending" do
      get guests_path(sort: "first_name", direction: "asc")
      expect_order("Adam", "Mia", "Zoe")
    end

    it "sorts by first name descending" do
      get guests_path(sort: "first_name", direction: "desc")
      expect_order("Zoe", "Mia", "Adam")
    end

    it "sorts by last name ascending" do
      get guests_path(sort: "last_name", direction: "asc")
      expect_order("Abbott", "Mercer", "Zhao")
    end

    it "sorts by age group with blanks last in both directions" do
      get guests_path(sort: "age_group", direction: "asc")
      expect_order("Adam", "Zoe", "Mia")

      get guests_path(sort: "age_group", direction: "desc")
      expect_order("Zoe", "Adam", "Mia")
    end

    it "sorts by guest of with blanks last" do
      get guests_path(sort: "guest_of", direction: "asc")
      expect_order("Adam", "Zoe", "Mia")
    end

    it "sorts by priority highest first on the first click, with unset guests last" do
      oldest.update!(priority_level: 1)
      middle.update!(priority_level: nil)
      newest.update!(priority_level: 3)

      get guests_path
      expect(Nokogiri::HTML(response.body).at_css("th a[href*='sort=priority']")["href"])
        .to eq(guests_path(sort: "priority", direction: "desc"))

      get guests_path(sort: "priority", direction: "desc")
      expect_order("Mia", "Zoe", "Adam")
      expect(Nokogiri::HTML(response.body).at_css("th a[href*='sort=priority']")["href"])
        .to eq(guests_path(sort: "priority", direction: "asc"))

      get guests_path(sort: "priority", direction: "asc")
      expect_order("Zoe", "Mia", "Adam")
      expect(response.body).to include(%(href="#{guests_path(sort: "none")}"))
    end

    it "sorts by category name with uncategorised guests last" do
      get guests_path(sort: "category", direction: "asc")
      expect_order("Adam", "Zoe", "Mia")

      get guests_path(sort: "category", direction: "desc")
      expect_order("Zoe", "Adam", "Mia")
    end

    it "sorts by each guest's first tag with untagged guests last" do
      usher = create(:entourage_tag, event: event, name: "Usher")
      aide  = create(:entourage_tag, event: event, name: "Aide")
      host  = create(:entourage_tag, event: event, name: "Host")
      oldest.entourage_tags << [ usher, aide ]
      middle.entourage_tags << host

      get guests_path(sort: "tags", direction: "asc")
      expect_order("Adam", "Zoe", "Mia")

      get guests_path(sort: "tags", direction: "desc")
      expect_order("Zoe", "Adam", "Mia")
    end

    it "marks only the active column with aria-sort and offers the opposite direction" do
      get guests_path(sort: "first_name", direction: "asc")

      expect(response.body.scan('aria-sort="ascending"').size).to eq(1)
      expect(response.body.scan('aria-sort="none"').size).to eq(6)
      expect(response.body).to include(%(href="#{guests_path(sort: "first_name", direction: "desc")}"))
      expect(response.body).to include(%(href="#{guests_path(sort: "category", direction: "asc")}"))
    end

    it "leaves the rsvp heading unsortable" do
      get guests_path(sort: "first_name", direction: "asc")
      doc = Nokogiri::HTML(response.body)

      expect(doc.css("thead th").size).to eq(10)
      expect(doc.css("thead th a").size).to eq(7)
      expect(doc.css("thead th")[1].text.strip).to eq("RSVP")
      expect(doc.css("thead th")[1].css("a")).to be_empty
    end

    it "keeps the same columns whether or not rows can be dragged" do
      get guests_path(sort: "first_name", direction: "asc")
      sorted = Nokogiri::HTML(response.body)

      expect(sorted.css("tbody tr").map { |row| row.css("td").size }).to all(eq(10))
      expect(sorted.css("[data-sortable-handle]")).to be_empty
    end

    it "offers drag handles in the default manual order" do
      get guests_path
      doc = Nokogiri::HTML(response.body)

      expect(doc.css("thead th").size).to eq(10)
      expect(doc.at_css("##{Views::Guests::Index.table_body_dom_id}")["data-controller"]).to eq("sortable")
      expect(doc.css("[data-sortable-handle]").size).to eq(3)
    end

    it "hides drag handles while a column sort is active" do
      get guests_path(sort: "first_name", direction: "asc")
      doc = Nokogiri::HTML(response.body)

      expect(doc.at_css("##{Views::Guests::Index.table_body_dom_id}")["data-controller"]).to be_nil
      expect(doc.css("[data-sortable-handle]")).to be_empty
    end

    it "ignores an unpermitted sort column and falls back to newest first" do
      get guests_path(sort: "rsvp_at; DROP TABLE guests", direction: "asc")

      expect(response).to have_http_status(:success)
      expect_order("Mia", "Adam", "Zoe")
    end

    it "ignores an unpermitted direction" do
      get guests_path(sort: "first_name", direction: "asc; DROP TABLE guests")

      expect(response).to have_http_status(:success)
      expect_order("Adam", "Mia", "Zoe")
    end

    it "sorts within an rsvp filter" do
      get guests_path(rsvp: "attending", sort: "first_name", direction: "asc")

      expect_order("Mia", "Zoe")
    end

    it "keeps the rsvp filter on every sort link" do
      get guests_path(rsvp: "attending")

      expect(response.body).to include(
        %(href="#{guests_path(rsvp: "attending", sort: "first_name", direction: "asc")}")
      )
    end

    it "keeps the active sort on every filter link" do
      get guests_path(sort: "first_name", direction: "asc")

      expect(response.body).to include(
        %(href="#{guests_path(sort: "first_name", direction: "asc", rsvp: "declined")}")
      )
      expect(response.body).to include(
        %(href="#{guests_path(sort: "first_name", direction: "asc")}")
      )
    end

    it "remembers the chosen sort on a later visit without params" do
      get guests_path(sort: "first_name", direction: "asc")
      get guests_path

      expect_order("Adam", "Mia", "Zoe")
      expect(response.body).to include('aria-sort="ascending"')
    end

    it "persists the sort on the user and survives a new session" do
      get guests_path(sort: "last_name", direction: "asc")

      expect(user.reload.sort_preference("guests"))
        .to eq({ "column" => "last_name", "direction" => "asc" })

      reset!
      sign_in user
      post account_session_path, params: { account_id: account.id }
      get guests_path

      expect_order("Abbott", "Mercer", "Zhao")
    end

    it "does not leak one user's sort preference to another" do
      get guests_path(sort: "first_name", direction: "asc")

      other_user = create(:user)
      account.account_users.create!(user: other_user)
      reset!
      sign_in other_user
      post account_session_path, params: { account_id: account.id }
      get guests_path

      expect_order("Mia", "Adam", "Zoe")
      expect(other_user.reload.sort_preferences).to eq({})
    end

    it "clears the saved preference when the reset link is followed" do
      get guests_path(sort: "first_name", direction: "asc")
      expect(user.reload.sort_preferences).to be_present

      get guests_path(sort: "none")

      expect(user.reload.sort_preferences).to eq({})
      expect_order("Mia", "Adam", "Zoe")
      expect(response.body.scan('aria-sort="none"').size).to eq(7)
    end

    it "offers the reset link once the active column is descending" do
      get guests_path(sort: "first_name", direction: "desc")

      expect(response.body).to include(%(href="#{guests_path(sort: "none")}"))
    end

    it "does not let a speculative prefetch overwrite the saved sort" do
      get guests_path(sort: "first_name", direction: "asc")

      get guests_path(sort: "first_name", direction: "desc"),
          headers: { "X-Sec-Purpose" => "prefetch" }

      expect(response).to have_http_status(:success)
      expect(user.reload.sort_preference("guests"))
        .to eq({ "column" => "first_name", "direction" => "asc" })
    end

    it "does not let a speculative prefetch clear the saved sort" do
      get guests_path(sort: "first_name", direction: "asc")

      get guests_path(sort: "none"), headers: { "X-Sec-Purpose" => "prefetch" }

      expect(user.reload.sort_preference("guests"))
        .to eq({ "column" => "first_name", "direction" => "asc" })
    end

    it "opts the sort headings and sort menu out of turbo prefetching" do
      get guests_path
      sort_links = Nokogiri::HTML(response.body).css("th[aria-sort] a, a[role=menuitem][href*='sort=']")

      expect(sort_links.size).to eq(14)
      expect(sort_links.map { |link| link["data-turbo-prefetch"] }).to all(eq("false"))
    end

    it "does not save a preference for a visit with no sort params" do
      get guests_path

      expect(user.reload.sort_preferences).to eq({})
    end

    it "keeps the index query count flat as guests are added" do
      newest.update!(entourage_tags: event.entourage_tags.first(1))
      get guests_path(sort: "category", direction: "asc")
      baseline = count_queries { get guests_path(sort: "category", direction: "asc") }

      create_list(:guest, 8, :with_category, event: event).each do |listed_guest|
        listed_guest.update!(entourage_tags: event.entourage_tags.first(2))
      end

      expect(count_queries { get guests_path(sort: "category", direction: "asc") }).to eq(baseline)
    end
  end

  describe "guest groups" do
    let(:turbo_stream_headers) { { "Accept" => "text/vnd.turbo-stream.html" } }
    let!(:guest_group) { create(:guest_group, event: event, name: "Santos Family") }
    let!(:grouped_guest) { create(:guest, event: event, guest_group: guest_group) }
    let!(:ungrouped_guest) { create(:guest, event: event) }

    def row_ids_in(document, body_dom_id)
      document.css("##{body_dom_id} tr[data-id]").map { |row| row["id"] }
    end

    it "lists grouped guests inside their group's box and the rest above it" do
      get guests_path
      document = Nokogiri::HTML(response.body)

      expect(row_ids_in(document, Views::Guests::Index.table_body_dom_id)).to eq([ Views::Guests::Row.dom_id(ungrouped_guest) ])
      expect(row_ids_in(document, Views::GuestGroups::Section.body_dom_id(guest_group))).to eq([ Views::Guests::Row.dom_id(grouped_guest) ])
      expect(document.at_css("##{Views::GuestGroups::Legend.dom_id(guest_group)} h3").text).to eq("Santos Family")
    end

    def rsvp_summary_in(document, group)
      document.at_css("##{Views::GuestGroups::RsvpSummary.dom_id(group)}").text
    end

    def streamed_rsvp_summary(group)
      Nokogiri::HTML(response.body)
        .at_css("turbo-stream[action='replace'][target='#{Views::GuestGroups::RsvpSummary.dom_id(group)}']")
        .text.strip
    end

    it "shows how many of each group's seats are attending, counting plus ones" do
      empty_group = create(:guest_group, event: event)
      family = create(:guest_group, event: event)
      named = { allow_plus_one: true, plus_one_first_name: "Leo", plus_one_last_name: "Cruz" }
      create(:guest, :attending, event: event, guest_group: family, **named)
      create(:guest, :attending, event: event, guest_group: family, allow_plus_one: true)
      create(:guest, event: event, guest_group: family, allow_plus_one: true)

      get guests_path
      document = Nokogiri::HTML(response.body)
      summary = document.at_css("##{Views::GuestGroups::RsvpSummary.dom_id(family)}")

      expect(rsvp_summary_in(document, guest_group)).to eq("0 of 1 attending")
      expect(rsvp_summary_in(document, empty_group)).to eq("0 of 0 attending")
      expect(summary.text).to eq("3 of 6 attending")
      expect(summary["title"]).to eq("6 seats: 3 attending, 1 declined, 2 no reply")
      expect(summary.at_css(".text-success").text).to eq("3")
      expect(document.at_css("##{Views::GuestGroups::RsvpSummary.dom_id(empty_group)} .text-success")).to be_nil
    end

    it "keeps the group's whole summary while the list is filtered" do
      create(:guest, :attending, event: event, guest_group: guest_group)

      get guests_path(rsvp: "attending")

      expect(rsvp_summary_in(Nokogiri::HTML(response.body), guest_group)).to eq("1 of 2 attending")
    end

    it "refreshes the group's summary when an RSVP changes or a plus one is toggled" do
      patch guest_path(grouped_guest), params: { guest: { rsvp_status: "attending" } }, headers: turbo_stream_headers
      expect(streamed_rsvp_summary(guest_group)).to eq("1 of 1 attending")

      patch guest_path(grouped_guest), params: { guest: { allow_plus_one: "1" } }, headers: turbo_stream_headers
      expect(streamed_rsvp_summary(guest_group)).to eq("1 of 2 attending")
    end

    it "refreshes the group's summary when a guest is added to or deleted from the group" do
      post guests_path, params: { guest: { first_name: "Ana", last_name: "Santos", guest_group_id: guest_group.id } }, headers: turbo_stream_headers
      expect(streamed_rsvp_summary(guest_group)).to eq("0 of 2 attending")

      delete guest_path(grouped_guest), headers: turbo_stream_headers
      expect(streamed_rsvp_summary(guest_group)).to eq("0 of 1 attending")
    end

    it "refreshes both group summaries when a guest is edited or dragged into another group" do
      other_group = create(:guest_group, event: event)

      patch guest_path(grouped_guest), params: { guest: { guest_group_id: other_group.id } }, headers: turbo_stream_headers
      expect(streamed_rsvp_summary(guest_group)).to eq("0 of 0 attending")
      expect(streamed_rsvp_summary(other_group)).to eq("0 of 1 attending")

      patch reorder_guests_path, params: { guest_group_id: guest_group.id, moved_guest_id: grouped_guest.id, guest_ids: [ grouped_guest.id ] },
                                 headers: turbo_stream_headers
      expect(streamed_rsvp_summary(guest_group)).to eq("0 of 1 attending")
      expect(streamed_rsvp_summary(other_group)).to eq("0 of 0 attending")
      expect(response.body).not_to include('action="toast"')
    end

    it "lets guests be dragged between the ungrouped list and every group" do
      get guests_path
      document = Nokogiri::HTML(response.body)

      [ Views::Guests::Index.table_body_dom_id, Views::GuestGroups::Section.body_dom_id(guest_group) ].each do |body_dom_id|
        body = document.at_css("##{body_dom_id}")
        expect(body["data-sortable-group-value"]).to eq("guests")
        expect(body["data-sortable-group-param-value"]).to eq("guest_group_id")
      end
      expect(document.at_css("##{Views::GuestGroups::Section.body_dom_id(guest_group)}")["data-sortable-group-id-value"]).to eq(guest_group.id.to_s)
    end

    it "shows an empty group as a drop target" do
      empty_group = create(:guest_group, event: event)

      get guests_path
      body = Nokogiri::HTML(response.body).at_css("##{Views::GuestGroups::Section.body_dom_id(empty_group)}")

      expect(body.css("tr[data-sortable-placeholder]").size).to eq(1)
    end

    describe "with an RSVP filter" do
      let!(:empty_group) { create(:guest_group, event: event, name: "Ovenbird Circle") }
      let!(:declined_group) { create(:guest_group, event: event, name: "Ovenbird Friends") }
      let!(:declined_guest) { create(:guest, :declined, event: event, guest_group: declined_group) }

      def listed_legend_ids
        Nokogiri::HTML(response.body).css("tbody[id$='-legend']").map { |legend| legend["id"] }
      end

      def legend_ids_for(*guest_groups)
        guest_groups.map { |listed_group| Views::GuestGroups::Legend.dom_id(listed_group) }
      end

      it "lists only the groups with a member matching the filter" do
        get guests_path(rsvp: "declined")
        expect(listed_legend_ids).to eq(legend_ids_for(declined_group))

        get guests_path
        expect(listed_legend_ids).to eq(legend_ids_for(guest_group, empty_group, declined_group))
      end

      it "offers the group's other members behind a Show More link" do
        attending_member = create(:guest, :attending, event: event, guest_group: declined_group)

        get guests_path(rsvp: "declined")
        document = Nokogiri::HTML(response.body)
        link = document.at_css("##{Views::GuestGroups::MoreMembers.dom_id(declined_group)} a")
        expect(row_ids_in(document, Views::GuestGroups::Section.body_dom_id(declined_group))).to eq([ Views::Guests::Row.dom_id(declined_guest) ])
        expect(link["aria-label"]).to eq("Show 1 more member of Ovenbird Friends")

        get link["href"], headers: turbo_stream_headers
        append = Nokogiri::HTML(response.body).at_css("turbo-stream[action='append'][target='#{Views::GuestGroups::Section.body_dom_id(declined_group)}']")
        expect(Nokogiri::HTML(append.at_css("template").inner_html).css("tr[data-id]").map { |row| row["id"] })
          .to eq([ Views::Guests::Row.dom_id(attending_member) ])
      end

      it "leaves out the Show More link when every member matches or no filter is active" do
        get guests_path(rsvp: "declined")
        expect(response.body).not_to include(Views::GuestGroups::MoreMembers.dom_id(declined_group))

        create(:guest, :attending, event: event, guest_group: declined_group)
        get guests_path
        expect(response.body).not_to include(Views::GuestGroups::MoreMembers.dom_id(declined_group))
      end

      it "keeps the filtered query count flat as groups are added" do
        get guests_path(rsvp: "declined")
        baseline = count_queries { get guests_path(rsvp: "declined") }

        create_list(:guest_group, 3, event: event).each do |added_group|
          create(:guest, :declined, event: event, guest_group: added_group)
          create(:guest, :attending, event: event, guest_group: added_group)
        end

        expect(count_queries { get guests_path(rsvp: "declined") }).to eq(baseline)
      end

      it "leaves out groups found by name when no member matches the filter" do
        get guests_path(rsvp: "declined", q: "ovenbird")
        expect(listed_legend_ids).to eq(legend_ids_for(declined_group))

        get guests_path(rsvp: "attending", q: "ovenbird")
        expect(listed_legend_ids).to be_empty
        expect(response.body).to include("No guests match your search.")
      end

      it "does not repeat sections on the next page when the last group shown stops matching" do
        later_group = create(:guest_group, event: event)
        create(:guest, :declined, event: event, guest_group: later_group)
        create_list(:guest, Guests::Paginate::PER_PAGE - 1, :declined, event: event)

        get guests_path(rsvp: "declined")
        expect(listed_legend_ids).to eq(legend_ids_for(declined_group))
        next_page_src = Nokogiri::HTML(response.body).at_css("##{Views::Guests::NextPage.dom_id}")["src"]
        declined_guest.update!(rsvp_status: :attending)
        create(:guest, :declined, event: event, guest_group: guest_group)

        get next_page_src, headers: { "Turbo-Frame" => Views::Guests::NextPage.dom_id }
        sections = Nokogiri::HTML(response.body).at_css("turbo-stream[action='append'][target='#{Views::Guests::Index.table_dom_id}'] template").inner_html
        expect(sections).to include(Views::GuestGroups::Legend.dom_id(later_group))
        expect(sections).not_to include(Views::GuestGroups::Legend.dom_id(guest_group), Views::GuestGroups::Legend.dom_id(declined_group))
      end
    end

    it "offers the groups on the guest form" do
      get edit_guest_path(ungrouped_guest), headers: { "Turbo-Frame" => Views::Guests::Form.frame_id(ungrouped_guest) }

      expect(response.body).to include(%(name="guest[guest_group_id]"))
      expect(response.body).to include("Santos Family")
    end

    it "adds a new guest straight into the chosen group without refreshing the page" do
      post guests_path, params: { guest: { first_name: "Ana", last_name: "Santos", guest_group_id: guest_group.id } }, headers: turbo_stream_headers

      new_guest = event.guests.find_by(first_name: "Ana")
      expect(new_guest.guest_group).to eq(guest_group)
      expect(response.body).not_to include(%(<turbo-stream action="refresh"))
      stream = Nokogiri::HTML(response.body).at_css("turbo-stream[action='prepend'][target='#{Views::GuestGroups::Section.body_dom_id(guest_group)}']")
      expect(stream.inner_html).to include(%(id="#{Views::Guests::Row.dom_id(new_guest)}"))
      expect(response.body).to include(%(action="toast"))
    end

    def moved_row_streams
      document = Nokogiri::HTML(response.body)
      yield document
      expect(response.body).not_to include(%(<turbo-stream action="refresh"))
      expect(response.body).to include(%(action="toast"))
    end

    it "moves an edited guest's row into its new group without refreshing the page" do
      patch guest_path(ungrouped_guest), params: { guest: { guest_group_id: guest_group.id } }, headers: turbo_stream_headers

      expect(ungrouped_guest.reload.guest_group).to eq(guest_group)
      moved_row_streams do |document|
        expect(document.at_css("turbo-stream[action='remove'][target='#{Views::Guests::Row.dom_id(ungrouped_guest)}']")).to be_present
        prepend = document.at_css("turbo-stream[action='prepend'][target='#{Views::GuestGroups::Section.body_dom_id(guest_group)}']")
        expect(prepend.inner_html).to include(%(id="#{Views::Guests::Row.dom_id(ungrouped_guest)}"))
      end
    end

    it "moves an edited guest's row out of its group without refreshing the page" do
      patch guest_path(grouped_guest), params: { guest: { guest_group_id: "" } }, headers: turbo_stream_headers

      expect(grouped_guest.reload.guest_group).to be_nil
      moved_row_streams do |document|
        prepend = document.at_css("turbo-stream[action='prepend'][target='#{Views::Guests::Index.table_body_dom_id}']")
        expect(prepend.inner_html).to include(%(id="#{Views::Guests::Row.dom_id(grouped_guest)}"))
      end
    end

    it "replaces the row in place when the group does not change" do
      patch guest_path(grouped_guest), params: { guest: { rsvp_status: "attending" } }, headers: turbo_stream_headers

      expect(grouped_guest.reload.guest_group).to eq(guest_group)
      expect(response.body).to include(%(<turbo-stream action="replace" target="#{Views::Guests::Row.dom_id(grouped_guest)}">))
    end

    it "ignores a group from another event" do
      outsider_group = create(:guest_group)

      patch guest_path(ungrouped_guest), params: { guest: { guest_group_id: outsider_group.id } }

      expect(ungrouped_guest.reload.guest_group).to be_nil
    end

    it "moves a dragged guest into the group it was dropped on" do
      patch reorder_guests_path, params: {
        guest_group_id: guest_group.id, moved_guest_id: ungrouped_guest.id, guest_ids: [ ungrouped_guest.id, grouped_guest.id ]
      }, headers: turbo_stream_headers

      expect(response).to have_http_status(:ok)
      expect(ungrouped_guest.reload.guest_group).to eq(guest_group)
    end

    it "clears the leader marker when a group's leader is dragged out of it" do
      guest_group.update!(leader: grouped_guest)

      patch reorder_guests_path, params: { guest_group_id: "", moved_guest_id: grouped_guest.id, guest_ids: [ grouped_guest.id, ungrouped_guest.id ] },
                                 headers: turbo_stream_headers

      expect(guest_group.reload.leader).to be_nil
      expect(response.body).to include(%(<turbo-stream action="replace" target="#{Views::Guests::LeaderMarker.dom_id(grouped_guest)}">))
      expect(response.body).to include('action="toast"')
    end

    it "shows a leader marker on the group leader's row" do
      guest_group.update!(leader: grouped_guest)

      get guests_path

      document = Nokogiri::HTML(response.body)
      expect(document.at_css("##{Views::Guests::LeaderMarker.dom_id(grouped_guest)} [aria-label='Group leader']")).to be_present
      expect(document.at_css("##{Views::Guests::LeaderMarker.dom_id(ungrouped_guest)} [aria-label='Group leader']")).to be_nil
    end

    it "leaves groups alone when a reorder moves nobody between lists" do
      patch reorder_guests_path, params: { guest_group_id: "", guest_ids: [ grouped_guest.id, ungrouped_guest.id ] }

      expect(response).to have_http_status(:no_content)
      expect(grouped_guest.reload.guest_group).to eq(guest_group)
    end

    it "rejects a drop onto a group from another event" do
      patch reorder_guests_path, params: { guest_group_id: create(:guest_group).id, moved_guest_id: ungrouped_guest.id, guest_ids: [ ungrouped_guest.id ] }

      expect(response).to have_http_status(:unprocessable_content)
      expect(ungrouped_guest.reload.guest_group).to be_nil
    end

    it "keeps the index query count flat as groups are added" do
      get guests_path
      baseline = count_queries { get guests_path }

      create_list(:guest_group, 3, event: event).each do |added_group|
        create(:guest, event: event, guest_group: added_group)
      end

      expect(count_queries { get guests_path }).to eq(baseline)
    end

    describe "searching" do
      let!(:guest_group) { create(:guest_group, event: event, name: "Brightwater Clan") }
      let!(:grouped_guest) { create(:guest, event: event, guest_group: guest_group, first_name: "Qorvanne", last_name: "Zyndrell") }
      let!(:other_member) { create(:guest, event: event, guest_group: guest_group, first_name: "Jexilla", last_name: "Zyndrell") }
      let!(:unmatched_group) { create(:guest_group, event: event, name: "Ovenbird Circle") }
      let!(:unmatched_member) { create(:guest, event: event, guest_group: unmatched_group, first_name: "Vupkinder", last_name: "Oxlade") }

      def document = Nokogiri::HTML(response.body)

      def more_members_link(guest_group)
        document.at_css("##{Views::GuestGroups::MoreMembers.dom_id(guest_group)} a")
      end

      it "lists a group whose name matches with its members hidden behind a Show More link" do
        get guests_path(q: "brightwater")

        expect(document.at_css("##{Views::GuestGroups::Legend.dom_id(guest_group)}")).to be_present
        expect(row_ids_in(document, Views::GuestGroups::Section.body_dom_id(guest_group))).to be_empty
        expect(more_members_link(guest_group).text).to eq("Show More")
        expect(more_members_link(guest_group)["data-turbo-stream"]).not_to be_nil
        expect(document.at_css("##{Views::Guests::EmptyRow.dom_id}")).to be_nil
      end

      it "leaves out the ungrouped drop-target message" do
        get guests_path(q: "brightwater")

        expect(response.body).not_to include(Views::Guests::Index::UNGROUPED_MESSAGE)
        expect(response.body).not_to include(Views::Guests::Index::STATIC_UNGROUPED_MESSAGE)

        get guests_path
        expect(response.body).to include(Views::Guests::Index::UNGROUPED_MESSAGE)
      end

      it "hides groups with no matching name or member" do
        get guests_path(q: "brightwater")

        expect(document.at_css("##{Views::GuestGroups::Legend.dom_id(unmatched_group)}")).to be_nil
      end

      it "shows a matching member inside its group with a Show More link for the others" do
        get guests_path(q: "qorvanne")

        expect(row_ids_in(document, Views::GuestGroups::Section.body_dom_id(guest_group))).to eq([ Views::Guests::Row.dom_id(grouped_guest) ])
        expect(more_members_link(guest_group)).to be_present
      end

      it "leaves out the Show More link when every member matches" do
        get guests_path(q: "zyndrell")

        expect(row_ids_in(document, Views::GuestGroups::Section.body_dom_id(guest_group)))
          .to match_array([ grouped_guest, other_member ].map { |member| Views::Guests::Row.dom_id(member) })
        expect(more_members_link(guest_group)).to be_nil
      end

      it "leaves out the Show More link for a group's only member" do
        get guests_path(q: "vupkinder")

        expect(row_ids_in(document, Views::GuestGroups::Section.body_dom_id(unmatched_group))).to eq([ Views::Guests::Row.dom_id(unmatched_member) ])
        expect(more_members_link(unmatched_group)).to be_nil
      end

      it "appends the hidden members to the group and drops the link" do
        get guests_path(q: "qorvanne")
        get more_members_link(guest_group)["href"], headers: turbo_stream_headers

        expect(response.media_type).to eq("text/vnd.turbo-stream.html")
        append = document.at_css("turbo-stream[action='append'][target='#{Views::GuestGroups::Section.body_dom_id(guest_group)}']")
        appended_ids = Nokogiri::HTML(append.at_css("template").inner_html).css("tr[data-id]").map { |row| row["id"] }
        expect(appended_ids).to eq([ Views::Guests::Row.dom_id(other_member) ])
        expect(document.at_css("turbo-stream[action='remove'][target='#{Views::GuestGroups::MoreMembers.dom_id(guest_group)}']")).to be_present
      end

      it "reveals every other member when the search is combined with an RSVP filter" do
        grouped_guest.update!(rsvp_status: :declined)
        attending_member = create(:guest, :attending, event: event, guest_group: guest_group, first_name: "Lumivar", last_name: "Zyndrell")

        get group_members_guests_path(guest_group_id: guest_group.id, q: "qorvanne", rsvp: "declined"), headers: turbo_stream_headers

        append = document.at_css("turbo-stream[action='append']")
        appended_ids = Nokogiri::HTML(append.at_css("template").inner_html).css("tr[data-id]").map { |row| row["id"] }
        expect(appended_ids).to match_array([ other_member, attending_member ].map { |member| Views::Guests::Row.dom_id(member) })
      end

      it "refuses a group from another event" do
        get group_members_guests_path(guest_group_id: create(:guest_group).id, q: "qorvanne"), headers: turbo_stream_headers

        expect(response).to have_http_status(:not_found)
      end

      it "keeps the search query count flat as matching groups are added" do
        get guests_path(q: "brightwater")
        baseline = count_queries { get guests_path(q: "brightwater") }

        create_list(:guest_group, 3, event: event).each_with_index do |added_group, index|
          added_group.update!(name: "Brightwater #{index}")
          create_list(:guest, 2, event: event, guest_group: added_group)
        end

        expect(count_queries { get guests_path(q: "brightwater") }).to eq(baseline)
      end
    end
  end

  describe "PATCH /guests/reorder" do
    let!(:first)  { create(:guest, event: event, first_name: "First") }
    let!(:second) { create(:guest, event: event, first_name: "Second") }
    let!(:third)  { create(:guest, event: event, first_name: "Third") }

    def manual_order = event.guests.order(:position, id: :desc).pluck(:first_name)

    it "saves the dragged order and shows it on the next visit" do
      patch reorder_guests_path, params: { guest_ids: [ first.id, third.id, second.id ] }

      expect(response).to have_http_status(:no_content)
      expect(manual_order).to eq(%w[First Third Second])

      get guests_path
      row_ids = Nokogiri::HTML(response.body).css("##{Views::Guests::Index.table_body_dom_id} tr").map { |row| row["id"] }
      expect(row_ids).to eq([ first, third, second ].map { |guest| Views::Guests::Row.dom_id(guest) })
    end

    it "ignores guests from another event" do
      outsider = create(:guest)

      patch reorder_guests_path, params: { guest_ids: [ outsider.id, first.id, third.id, second.id ] }

      expect(manual_order).to eq(%w[First Third Second])
      expect(outsider.reload.position).to eq(0)
    end

    it "rejects a request with no guests of this event" do
      patch reorder_guests_path, params: { guest_ids: [ create(:guest).id ] }

      expect(response).to have_http_status(:unprocessable_content)
      expect(manual_order).to eq(%w[Third Second First])
    end
  end

  describe "pagination" do
    let(:frame_headers) { { "Turbo-Frame" => Views::Guests::NextPage.dom_id } }

    def document = Nokogiri::HTML(response.body)

    def guest_row_ids = document.css("tr[id^='guest-row-']").map { |row| row["id"] }

    def next_page_frame = document.at_css("turbo-frame##{Views::Guests::NextPage.dom_id}")

    def stream_for(action, target)
      document.at_css("turbo-stream[action='#{action}'][target='#{target}']")
    end

    def stream_row_ids(stream)
      Nokogiri::HTML(stream.at_css("template").inner_html).css("tr[id^='guest-row-']").map { |row| row["id"] }
    end

    def row_ids_for(guests) = guests.map { |listed_guest| Views::Guests::Row.dom_id(listed_guest) }

    def newest_first(guests) = guests.reverse

    def next_page_params = Rack::Utils.parse_nested_query(URI(next_page_frame["src"]).query)

    def next_page_src
      get guests_path
      next_page_frame["src"]
    end

    context "with more guests than fit on a page" do
      let!(:guests) { newest_first(create_list(:guest, Guests::Paginate::PER_PAGE + 5, event: event)) }

      it "renders the first page and a lazy frame for the next" do
        get guests_path

        expect(guest_row_ids).to eq(row_ids_for(guests.first(Guests::Paginate::PER_PAGE)))
        expect(next_page_frame["loading"]).to eq("lazy")
        expect(URI(next_page_frame["src"]).path).to eq(page_guests_path(format: :turbo_stream))
        expect(next_page_params).to include("sort" => "position", "direction" => "asc")
        expect(next_page_params["page"]).to include("after")
      end

      it "carries the sort and filter into the next page" do
        get guests_path(sort: "first_name", direction: "desc", rsvp: "no_reply")

        expect(next_page_params).to include("sort" => "first_name", "direction" => "desc", "rsvp" => "no_reply")
      end

      it "carries the search into the next page and pages through matches only" do
        matching = newest_first(create_list(:guest, Guests::Paginate::PER_PAGE + 2, event: event, last_name: "Searchable"))

        get guests_path(q: "searchable")
        expect(guest_row_ids).to eq(row_ids_for(matching.first(Guests::Paginate::PER_PAGE)))
        expect(next_page_params).to include("q" => "searchable")

        get next_page_frame["src"], headers: frame_headers
        expect(stream_row_ids(stream_for("append", Views::Guests::Index.table_body_dom_id))).to eq(row_ids_for(matching.last(2)))
      end

      it "appends the next page to the table and drops the frame on the last page" do
        get next_page_src, headers: frame_headers

        expect(response.media_type).to eq("text/vnd.turbo-stream.html")
        append = stream_for("append", Views::Guests::Index.table_body_dom_id)
        expect(stream_row_ids(append)).to eq(row_ids_for(guests.last(5)))
        expect(stream_for("remove", Views::Guests::NextPage.dom_id)).to be_present
      end

      it "replaces the frame with one for the following page while more remain" do
        create_list(:guest, Guests::Paginate::PER_PAGE, event: event)
        src = next_page_src

        get src, headers: frame_headers

        replacement = stream_for("replace", Views::Guests::NextPage.dom_id)
        frame = Nokogiri::HTML(replacement.at_css("template").inner_html).at_css("turbo-frame")
        expect(frame["src"]).to start_with(page_guests_path(format: :turbo_stream))
        expect(frame["src"]).not_to eq(src)
      end

      it "continues after the last guest shown when an earlier guest is deleted" do
        src = next_page_src
        guests.first.destroy

        get src, headers: frame_headers

        expect(stream_row_ids(stream_for("append", Views::Guests::Index.table_body_dom_id))).to eq(row_ids_for(guests.last(5)))
      end

      it "keeps the order page 1 was drawn in when another tab changes the saved sort" do
        src = next_page_src
        user.remember_sort_preference("guests", column: "first_name", direction: "desc")

        get src, headers: frame_headers

        expect(stream_row_ids(stream_for("append", Views::Guests::Index.table_body_dom_id))).to eq(row_ids_for(guests.last(5)))
        expect(user.reload.sort_preference("guests")).to include("column" => "first_name")
      end

      it "refuses a plain HTML request for a page" do
        get page_guests_path

        expect(response).to redirect_to(guests_path)
      end
    end

    it "renders no next page frame when every guest fits on one page" do
      create_list(:guest, Guests::Paginate::PER_PAGE, event: event)

      get guests_path

      expect(next_page_frame).to be_nil
    end

    context "with a group spanning pages" do
      let!(:family) { create(:guest_group, event: event, created_at: 2.days.ago) }
      let!(:friends) { create(:guest_group, event: event, created_at: 1.day.ago) }
      let!(:family_guests) { newest_first(create_list(:guest, Guests::Paginate::PER_PAGE + 2, event: event, guest_group: family)) }

      it "holds back the sections the first page does not reach" do
        get guests_path

        expect(document.at_css("##{Views::GuestGroups::Section.body_dom_id(family)}")).to be_present
        expect(document.at_css("##{Views::GuestGroups::Section.body_dom_id(friends)}")).to be_nil
        expect(next_page_params["page"]).to include("last_group_id" => family.id.to_s)
      end

      it "appends the rest of the group to its section and opens the later sections" do
        get next_page_src, headers: frame_headers

        rows = stream_for("append", Views::GuestGroups::Section.body_dom_id(family))
        expect(stream_row_ids(rows)).to eq(row_ids_for(family_guests.last(2)))
        sections = Nokogiri::HTML(stream_for("append", Views::Guests::Index.table_dom_id).at_css("template").inner_html)
        expect(sections.at_css("##{Views::GuestGroups::Section.body_dom_id(friends)}")).to be_present
      end
    end

    it "keeps the index query count flat past a page of guests" do
      create_list(:guest, 2, event: event, allow_plus_one: true)
      get guests_path
      baseline = count_queries { get guests_path }

      create_list(:guest, Guests::Paginate::PER_PAGE * 2, event: event, allow_plus_one: true)

      expect(count_queries { get guests_path }).to eq(baseline)
    end
  end
end
