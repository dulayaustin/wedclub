require "rails_helper"

RSpec.describe "Guests", type: :system do
  let(:user) { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event) { create(:event, account: account) }

  before do
    sign_in_as(user)
    select_account(account) # redirects to event show, setting event session
  end

  describe "GET /guests" do
    context "with existing guests" do
      let!(:guest) { event.guests.create!(first_name: "Alice", last_name: "Smith") }

      before { visit guests_path }

      it "loads the guest list page" do
        expect(page).to have_css("h1", text: "Guest List")
      end

      it "has an Add Guest button" do
        expect(page).to have_button("Add Guest")
      end

      it "displays the guest's name" do
        expect(page).to have_css("td", text: "Alice")
        expect(page).to have_css("td", text: "Smith")
      end
    end

    context "with no guests" do
      before { visit guests_path }

      it "shows the empty state message" do
        expect(page).to have_text("No guests yet. Add your first guest!")
      end
    end
  end

  describe "searching guests", js: true do
    let!(:maria) { event.guests.create!(first_name: "Maria", last_name: "Santos") }
    let!(:jose) { event.guests.create!(first_name: "Jose", last_name: "Reyes") }

    before { visit guests_path }

    def highlighted_texts
      page.evaluate_script("[...(CSS.highlights.get('search-match') || [])].map((range) => range.toString())")
    end

    it "narrows the rows as the planner types and restores them when cleared" do
      search_box = find("##{Views::Guests::Index.search_input_dom_id}")
      search_box.fill_in(with: "rEyEs")

      expect(page).to have_no_css("##{Views::Guests::Row.dom_id(maria)}")
      expect(page).to have_css("##{Views::Guests::Row.dom_id(jose)}")
      expect(page).to have_current_path(guests_path(q: "rEyEs"))
      expect(page.evaluate_script("document.activeElement.id")).to eq(Views::Guests::Index.search_input_dom_id)

      search_box.fill_in(with: "")

      expect(page).to have_css("##{Views::Guests::Row.dom_id(maria)}")
      expect(page).to have_css("##{Views::Guests::Row.dom_id(jose)}")
    end

    it "highlights the match in each row and keeps it after a row is replaced" do
      find("##{Views::Guests::Index.search_input_dom_id}").fill_in(with: "se rey")
      expect(page).to have_no_css("##{Views::Guests::Row.dom_id(maria)}")
      expect(highlighted_texts.uniq).to contain_exactly("se", "Rey")

      within("##{Views::Guests::Row.dom_id(jose)}") { click_button "Attending" }

      expect(page).to have_css("##{Views::Guests::Row.dom_id(jose)} button[aria-label='Attending'][aria-pressed='true']")
      wait_until { highlighted_texts.uniq.sort == %w[Rey se] }
    end

    it "clears the search from anywhere in the enlarged clear button" do
      search_box = find("##{Views::Guests::Index.search_input_dom_id}")
      search_box.fill_in(with: "reyes")
      expect(page).to have_no_css("##{Views::Guests::Row.dom_id(maria)}")

      bounds = search_box.evaluate_script("(({ right, top }) => ({ right, top }))(this.getBoundingClientRect())")
      page.driver.browser.mouse.click(x: bounds["right"] - 38, y: bounds["top"] + 6)

      expect(page).to have_css("##{Views::Guests::Row.dom_id(maria)}")
      expect(search_box.value).to eq("")
      expect(highlighted_texts).to be_empty
    end

    it "shows the empty state when no name matches" do
      find("##{Views::Guests::Index.search_input_dom_id}").fill_in(with: "nobody")

      expect(page).to have_text("No guests match your search.")
    end

    context "with a group" do
      let!(:guest_group) { event.guest_groups.create!(name: "Dela Cruz Family") }
      let!(:pedro) { event.guests.create!(first_name: "Pedro", last_name: "Dela Cruz", guest_group: guest_group) }
      let!(:lena) { event.guests.create!(first_name: "Lena", last_name: "Dela Cruz", guest_group: guest_group) }

      it "finds the group by name and reveals its members on Show More" do
        find("##{Views::Guests::Index.search_input_dom_id}").fill_in(with: "family")

        expect(page).to have_css("##{Views::GuestGroups::Legend.dom_id(guest_group)}", text: "Dela Cruz Family")
        expect(page).to have_no_css("##{Views::Guests::Row.dom_id(pedro)}")
        expect(highlighted_texts).to contain_exactly("Family")

        click_link "Show More"

        expect(page).to have_css("##{Views::Guests::Row.dom_id(pedro)}")
        expect(page).to have_css("##{Views::Guests::Row.dom_id(lena)}")
        expect(page).to have_no_link("Show More")
        expect(page).to have_current_path(guests_path(q: "family"))
      end

      it "shows a matching member inside the group with Show More for the rest" do
        find("##{Views::Guests::Index.search_input_dom_id}").fill_in(with: "pedro")

        within("##{Views::GuestGroups::Section.body_dom_id(guest_group)}") do
          expect(page).to have_css("##{Views::Guests::Row.dom_id(pedro)}")
          expect(page).to have_no_css("##{Views::Guests::Row.dom_id(lena)}")
        end

        click_link "Show More"

        expect(page).to have_css("##{Views::GuestGroups::Section.body_dom_id(guest_group)} ##{Views::Guests::Row.dom_id(lena)}")
      end
    end
  end

  describe "assigning a group leader", js: true do
    let!(:guest_group) { event.guest_groups.create!(name: "Dela Cruz Family") }
    let!(:pedro) { event.guests.create!(first_name: "Pedro", last_name: "Dela Cruz", guest_group: guest_group) }

    def choose_leader(option_text)
      click_button "Assign leader to group Dela Cruz Family"
      within("##{Views::GuestGroups::LeaderForm.dom_id(guest_group)}") do
        expect(page).to have_no_button("Save Leader")
        find("[role='combobox']").click
        find("[role='option']", text: option_text).click
      end
    end

    it "saves and closes the dialog as soon as a leader is selected or removed" do
      visit guests_path

      choose_leader("Pedro Dela Cruz")

      expect(page).to have_text("Pedro Dela Cruz is now the leader of Dela Cruz Family.")
      expect(page).to have_no_css("##{Views::GuestGroups::LeaderForm.dom_id(guest_group)}")
      expect(guest_group.reload.leader).to eq(pedro)

      choose_leader("No leader")

      expect(page).to have_text("Leader removed from Dela Cruz Family.")
      expect(page).to have_no_css("##{Views::GuestGroups::LeaderForm.dom_id(guest_group)}")
      expect(guest_group.reload.leader).to be_nil
    end
  end

  describe "rsvp" do
    let!(:attending_guest) { create(:guest, :attending, event: event, first_name: "Ada", last_name: "Attending") }
    let!(:silent_guest) { create(:guest, event: event, first_name: "Pat", last_name: "Silent") }

    def active_count_selector(filter) = "##{Views::Guests::RsvpCount.dom_id(filter, "trigger")}"

    def menu_count_selector(filter) = "##{Views::Guests::RsvpCount.dom_id(filter)}"

    it "filters from the dropdown, hides groups without a match and keeps the active count current", js: true do
      matching_group = create(:guest_group, event: event, name: "Santos Family")
      create(:guest_group, event: event, name: "Empty Circle")
      other_member = create(:guest, :attending, event: event, guest_group: matching_group)
      silent_guest.update!(guest_group: matching_group)

      visit guests_path
      expect(page).to have_css("h3", text: "Empty Circle")
      find(active_count_selector("all")).click
      click_link "No reply"

      expect(page).to have_css(active_count_selector("no_reply"), text: "1")
      expect(page).to have_css("h3", text: "Santos Family")
      expect(page).to have_no_css("h3", text: "Empty Circle")
      expect(page).to have_css("##{Views::Guests::Row.dom_id(silent_guest)}")
      expect(page).to have_no_css("##{Views::Guests::Row.dom_id(attending_guest)}")

      within("##{Views::Guests::Row.dom_id(silent_guest)}") { click_button "Declined" }
      expect(page).to have_css(menu_count_selector("declined"), text: "1", visible: :all)
      find("a[aria-label='Show 1 more member of Santos Family']").click
      expect(page).to have_css("##{Views::Guests::Row.dom_id(other_member)}")
      expect(page).to have_css("##{Views::Guests::Row.dom_id(silent_guest)}", count: 1)
      expect(page).to have_css(active_count_selector("no_reply"), text: "0")
    end

    it "records a reply and updates the filter counts", js: true do
      visit guests_path
      find(active_count_selector("all")).click
      expect(page).to have_css(menu_count_selector("attending"), text: "1")
      expect(page).to have_css(menu_count_selector("no_reply"), text: "1")
      find("body").send_keys(:escape)
      expect(page).to have_no_css(menu_count_selector("attending"))

      within("#guest-row-#{silent_guest.id}") { click_button "Attending" }

      expect(page).to have_css(menu_count_selector("attending"), text: "2", visible: :all)
      expect(page).to have_css(menu_count_selector("no_reply"), text: "0", visible: :all)
      expect(silent_guest.reload).to be_rsvp_attending
    end

    it "records a decline", js: true do
      visit guests_path

      within("#guest-row-#{silent_guest.id}") { click_button "Declined" }

      expect(page).to have_css(menu_count_selector("declined"), text: "1", visible: :all)
      expect(silent_guest.reload).to be_rsvp_declined
    end

    it "takes a reply back", js: true do
      visit guests_path

      within("#guest-row-#{attending_guest.id}") { click_button "No reply" }

      expect(page).to have_css(menu_count_selector("attending"), text: "0", visible: :all)
      expect(attending_guest.reload).to be_rsvp_no_reply
      expect(attending_guest.rsvp_at).to be_nil
    end
  end

  describe "on a mobile viewport", js: true do
    before do
      page.current_window.resize_to(390, 844)
      visit guests_path
    end

    it "keeps the filter in the header and opens the add sheets from the actions menu" do
      expect(page).to have_css("##{Views::Guests::RsvpCount.dom_id("all", "trigger")}")
      expect(page).to have_no_button("Add Guest")
      expect(page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")).to be(true)

      click_button "Guest list actions"
      click_button "Add Guest"
      within("form##{Views::Guests::Form.dom_id(Guest.new)}") do
        fill_in "guest[first_name]", with: "Mara"
        fill_in "guest[last_name]", with: "Santos"
        click_button "Add Guest"
      end

      expect(page).to have_css("tr[data-id]", text: "Mara Santos")

      click_button "Guest list actions"
      click_button "Add Group"
      expect(page).to have_css("form##{Views::GuestGroups::Form.dom_id(GuestGroup.new)}")
    end
  end

  describe "priority level", js: true do
    let!(:guest) { create(:guest, event: event, first_name: "Pat", last_name: "Priority") }

    it "sets and clears the priority from the table" do
      visit guests_path
      picker = "##{Views::Guests::Priority.dom_id(guest, "desktop")}"

      within(picker) do
        expect(page).to have_css("button[aria-label='High'][aria-pressed='true']")
        click_button "Low"
        expect(page).to have_css("button[aria-label='Low'][aria-pressed='true']")
      end
      expect(guest.reload.priority_level).to eq(1)

      within(picker) do
        click_button "Low"
        expect(page).to have_no_css("button[aria-pressed='true']")
      end
      expect(guest.reload.priority_level).to be_nil
      expect(page).to have_no_text("Guest updated.")
    end
  end

  describe "adding a guest via the sheet", js: true do
    before { visit guests_path }

    it "opens the Add Guest sheet and creates a guest" do
      click_button "Add Guest"
      expect(page).to have_css("h2", text: "Add Guest")

      fill_in "guest_first_name", with: "Bob"
      fill_in "guest_last_name", with: "Jones"
      within("form#guest-add-form") { click_button "Add Guest" }

      expect(page).to have_css("td", text: "Bob")
      expect(page).to have_css("td", text: "Jones")
    end

    it "tags a guest inline with combobox chips and saves on clicking outside" do
      bob = event.guests.create!(first_name: "Bob", last_name: "Jones")
      visit guests_path
      desktop_frame = "##{Views::Guests::EntourageTagsForm.frame_id(bob, 'desktop')}"

      within(desktop_frame) { click_link "Manage tags" }
      within(desktop_frame) { find("[data-slot='combobox-chip-input']").click }
      find("[role='option']", text: "Best Man").click
      within(desktop_frame) { find("[data-slot='combobox-chip-input']").fill_in(with: "nin") }
      find("[role='option']", exact_text: "Ninong").click
      within(desktop_frame) do
        expect(page).to have_css("[data-slot='combobox-chip']", text: "Best Man")
        expect(page).to have_css("[data-slot='combobox-chip']", text: "Ninong")
      end

      find("h1", text: "Guest List").click

      expect(page).to have_text("Guest tags updated.")
      within(desktop_frame) do
        expect(page).to have_no_css("[data-slot='combobox-chips']")
        expect(page).to have_text("Best Man")
        expect(page).to have_text("Ninong")
        expect(page).to have_link("Manage tags")
      end
      expect(bob.reload.entourage_tags.pluck(:name)).to contain_exactly("Best Man", "Ninong")
    end

    it "saves with the keyboard when Escape is pressed after closing the popup" do
      bob = event.guests.create!(first_name: "Bob", last_name: "Jones")
      visit guests_path
      desktop_frame = "#" + Views::Guests::EntourageTagsForm.frame_id(bob, "desktop")

      within(desktop_frame) { click_link "Manage tags" }
      chip_input = find("#{desktop_frame} [data-slot='combobox-chip-input']")
      chip_input.fill_in(with: "best")
      chip_input.send_keys(:down, :enter)
      within(desktop_frame) { expect(page).to have_css("[data-slot='combobox-chip']", text: "Best Man") }
      chip_input.send_keys(:escape)
      chip_input.send_keys(:escape)

      expect(page).to have_text("Guest tags updated.")
      within(desktop_frame) { expect(page).to have_link("Manage tags") }
      expect(bob.reload.entourage_tags.pluck(:name)).to eq([ "Best Man" ])
    end

    it "returns to the tag icon without saving when nothing changed" do
      bob = event.guests.create!(first_name: "Bob", last_name: "Jones")
      visit guests_path
      desktop_frame = "##{Views::Guests::EntourageTagsForm.frame_id(bob, 'desktop')}"

      within(desktop_frame) { click_link "Manage tags" }
      within(desktop_frame) { expect(page).to have_css("[data-slot='combobox-chips']") }

      find("h1", text: "Guest List").click

      within(desktop_frame) { expect(page).to have_link("Manage tags") }
      expect(page).to have_no_text("Guest tags updated.")
    end

    it "no longer offers tags in the guest form" do
      click_button "Add Guest"

      within("form#guest-add-form") do
        expect(page).to have_no_text("Tags")
        expect(page).to have_no_css("[data-slot='combobox-chip-input']")
      end
    end
  end

  describe "sorting the guests table" do
    let!(:adam) do
      create(:guest, event: event, first_name: "Adam", last_name: "Zhao",
                     rsvp_status: :attending, created_at: 2.days.ago)
    end
    let!(:zoe) do
      create(:guest, event: event, first_name: "Zoe", last_name: "Abbott",
                     rsvp_status: :declined, created_at: 1.day.ago)
    end

    before { visit guests_path }

    def first_guest_name
      page.first("tbody tr").text
    end

    def sort_by(label)
      within("thead") { click_link label }
    end

    it "lists the newest guest first by default" do
      expect(first_guest_name).to include("Zoe")
      expect(page).to have_css('th[aria-sort="none"]', count: 7)
    end

    it "sorts ascending on the first click of a heading" do
      sort_by "First Name"

      expect(first_guest_name).to include("Adam")
      expect(page).to have_css('th[aria-sort="ascending"]', text: "First Name")
    end

    it "toggles to descending on a second click" do
      sort_by "First Name"
      sort_by "First Name"

      expect(first_guest_name).to include("Zoe")
      expect(page).to have_css('th[aria-sort="descending"]', text: "First Name")
    end

    it "clears the sort on the third click of the same heading" do
      3.times { sort_by "First Name" }

      expect(page).to have_css('th[aria-sort="none"]', count: 7)
      expect(first_guest_name).to include("Zoe")
      expect(user.reload.sort_preferences).to eq({})
    end

    it "moves the active heading when another column is clicked" do
      sort_by "First Name"
      sort_by "Last Name"

      expect(page).to have_css('th[aria-sort="none"]', text: "First Name")
      expect(page).to have_css('th[aria-sort="ascending"]', text: "Last Name")
      expect(page).to have_css('th[aria-sort="ascending"]', count: 1)
      expect(first_guest_name).to include("Zoe")
    end

    it "leaves the rsvp heading unsortable" do
      expect(page).to have_css("thead th", count: 10)
      expect(page).to have_css("thead th a", count: 7)
      expect(page).to have_css("thead th:nth-child(2)", text: "RSVP")
    end

    it "keeps the rsvp filter when a heading is clicked" do
      click_link "Attending"
      sort_by "First Name"

      expect(page).to have_css('th[aria-sort="ascending"]', text: "First Name")
      expect(page).to have_text("Adam")
      expect(page).not_to have_css("tbody tr td", text: "Zoe")
    end

    it "keeps the active sort when a filter is clicked" do
      sort_by "First Name"
      click_link "Declined"

      expect(page).to have_css('th[aria-sort="ascending"]', text: "First Name")
      expect(page).to have_text("Zoe")
    end

    it "keeps the chosen sort when returning to the index" do
      sort_by "First Name"
      expect(first_guest_name).to include("Adam")

      visit event_venues_path
      visit guests_path

      expect(first_guest_name).to include("Adam")
      expect(page).to have_css('th[aria-sort="ascending"]', text: "First Name")
    end
  end

  describe "on a mobile viewport", js: true do
    let!(:guest) { event.guests.create!(first_name: "Alice", last_name: "Smith") }

    before do
      resize_window(390, 760)
      visit guests_path
    end

    it "edits a guest from the row actions menu" do
      within("##{Views::Guests::Row.dom_id(guest)}") do
        click_button "Actions"
        click_button "Edit"
      end

      fill_in "guest_first_name", with: "Alicia"
      click_button "Update Guest"

      expect(page).to have_css("##{Views::Guests::Row.dom_id(guest)}", text: "Alicia")
    end

    it "deletes a guest from the row actions menu" do
      within("##{Views::Guests::Row.dom_id(guest)}") do
        click_button "Actions"
        click_button "Delete"
      end

      within("[role=alertdialog]") { click_button "Delete" }

      expect(page).to have_no_css("##{Views::Guests::Row.dom_id(guest)}")
      expect(Guest.exists?(guest.id)).to be(false)
    end

    it "sorts from the sort menu" do
      click_button "Sort guests"
      click_link "Last Name"

      expect(page).to have_current_path(guests_path(sort: "last_name", direction: "asc"))
    end
  end

  describe "guest groups", js: true do
    let!(:guest) { create(:guest, event: event, first_name: "Ana", last_name: "Santos") }

    it "creates a group and shows it as a named box" do
      visit guests_path
      click_button "Add Group"
      fill_in "guest_group_name", with: "Santos Family"
      within("form##{Views::GuestGroups::Form.dom_id(GuestGroup.new)}") { click_button "Add Group" }

      guest_group = wait_until { event.guest_groups.find_by(name: "Santos Family") }
      expect(page).to have_css("##{Views::GuestGroups::Legend.dom_id(guest_group)}", text: "Santos Family")
      expect(page).to have_css("##{Views::GuestGroups::Section.body_dom_id(guest_group)}", text: "No guests in this group yet")
    end

    it "moves a guest into a group by dragging" do
      guest_group = create(:guest_group, event: event, name: "Santos Family")
      visit guests_path

      find("##{Views::Guests::Row.dom_id(guest)} [data-sortable-handle]")
        .drag_to(find("##{Views::GuestGroups::Section.body_dom_id(guest_group)} tr[data-sortable-placeholder]"), steps: 20)

      wait_until { guest.reload.guest_group == guest_group }
      expect(page).to have_css("##{Views::GuestGroups::Section.body_dom_id(guest_group)} ##{Views::Guests::Row.dom_id(guest)}")
      expect(page).to have_no_css("##{Views::GuestGroups::Section.body_dom_id(guest_group)} tr[data-sortable-placeholder]", visible: true)
    end

    it "adds an existing guest to a group from the group's add guest sheet" do
      guest_group = create(:guest_group, event: event, name: "Santos Family")
      visit guests_path

      click_button "Add guest to group Santos Family"
      fill_in Views::GuestGroups::AddGuestPanel.search_input_dom_id(guest_group), with: "Santos"
      within("##{Views::GuestGroups::GuestSearchResults.row_dom_id(guest)}") { click_button "Add Ana Santos to Santos Family" }

      wait_until { guest.reload.guest_group == guest_group }
      expect(page).to have_css("##{Views::GuestGroups::Section.body_dom_id(guest_group)} ##{Views::Guests::Row.dom_id(guest)}")
    end

    it "keeps the add guest sheet and its search open to add several existing guests" do
      guest_group = create(:guest_group, event: event, name: "Santos Family")
      second_guest = create(:guest, event: event, first_name: "Ben", last_name: "Santos")
      search_input_id = Views::GuestGroups::AddGuestPanel.search_input_dom_id(guest_group)
      visit guests_path

      click_button "Add guest to group Santos Family"
      fill_in search_input_id, with: "Santos"
      click_button "Add Ana Santos to Santos Family"

      expect(page).to have_no_css("##{Views::GuestGroups::GuestSearchResults.row_dom_id(guest)}")
      expect(page).to have_field(search_input_id, with: "Santos")

      click_button "Add Ben Santos to Santos Family"

      expect(page).to have_text('No guests outside this group match "Santos".')
      expect(page).to have_field(search_input_id, with: "Santos")
      expect(guest_group.guests).to contain_exactly(guest, second_guest)
    end

    it "picks and clears a guest's group by searching the group combobox" do
      guest_group = create(:guest_group, event: event, name: "Santos Family")
      create(:guest_group, event: event, name: "College Friends")
      form_selector = "form##{Views::Guests::Form.dom_id(guest)}"
      visit guests_path

      within("##{Views::Guests::Row.dom_id(guest)}") { click_button "Edit" }
      within(form_selector) do
        find("button[role='combobox']", text: "No group").click
        find("[role='dialog'] input[role='combobox']").fill_in(with: "sant")
        expect(page).to have_no_css("[role='option']", text: "College Friends")
        find("[role='option']", exact_text: "Santos Family").click
        expect(page).to have_css("button[role='combobox']", text: "Santos Family")
        click_button "Update Guest"
      end

      expect(page).to have_css("##{Views::GuestGroups::Section.body_dom_id(guest_group)} ##{Views::Guests::Row.dom_id(guest)}")
      expect(guest.reload.guest_group).to eq(guest_group)
      expect(page).to have_no_css(form_selector)

      within("##{Views::Guests::Row.dom_id(guest)}") { click_button "Edit" }
      within(form_selector) do
        find("button[role='combobox']", text: "Santos Family").click
        find("[role='option']", exact_text: "No group").click
        click_button "Update Guest"
      end

      expect(page).to have_css("##{Views::Guests::Index.table_body_dom_id} ##{Views::Guests::Row.dom_id(guest)}")
      expect(guest.reload.guest_group).to be_nil
    end

    it "adds a new guest to a group with the group locked" do
      guest_group = create(:guest_group, event: event, name: "Santos Family")
      visit guests_path

      click_button "Add guest to group Santos Family"
      click_button "New guest"
      expect(page).to have_field("Group", with: "Santos Family", readonly: true)
      fill_in "guest_first_name", with: "Bea"
      fill_in "guest_last_name", with: "Reyes"
      within("form##{Views::Guests::Form.dom_id(Guest.new)}") { click_button "Add Guest" }

      new_guest = wait_until { event.guests.find_by(first_name: "Bea", last_name: "Reyes") }
      expect(new_guest.guest_group).to eq(guest_group)
      expect(page).to have_css("##{Views::GuestGroups::Section.body_dom_id(guest_group)} ##{Views::Guests::Row.dom_id(new_guest)}")
    end
  end

  describe "reordering by drag and drop", js: true do
    let!(:first)  { create(:guest, event: event, first_name: "First", last_name: "Guest") }
    let!(:second) { create(:guest, event: event, first_name: "Second", last_name: "Guest") }

    it "saves the new order" do
      visit guests_path
      expect(page).to have_css("##{Views::Guests::Row.dom_id(first)} [data-sortable-handle]")

      find("##{Views::Guests::Row.dom_id(first)} [data-sortable-handle]")
        .drag_to(find("##{Views::Guests::Row.dom_id(second)}"), steps: 20)

      wait_until { event.guests.order(:position, id: :desc).pluck(:first_name) == %w[First Second] }
    end

    it "keeps a plus one row under its guest" do
      first.update!(allow_plus_one: true)

      visit guests_path
      expect(page).to have_css("##{Views::Guests::Row.plus_one_dom_id(first)}")

      find("##{Views::Guests::Row.dom_id(first)} [data-sortable-handle]")
        .drag_to(find("##{Views::Guests::Row.dom_id(second)}"), steps: 20)

      wait_until { event.guests.order(:position, id: :desc).pluck(:first_name) == %w[First Second] }
      expect(page).to have_css("##{Views::Guests::Row.dom_id(first)} + ##{Views::Guests::Row.plus_one_dom_id(first)}")
    end
  end

  describe "infinite scrolling", js: true do
    let!(:family) { create(:guest_group, event: event, name: "Family") }

    before do
      create_list(:guest, Guests::Paginate::PER_PAGE + 5, event: event)
      create_list(:guest, 3, event: event, guest_group: family)
      visit guests_path
    end

    it "loads the remaining guests and groups as the list scrolls into view" do
      expect(page).to have_css("tr[id^='guest-row-']", count: Guests::Paginate::PER_PAGE)

      page.scroll_to(find("##{Views::Guests::NextPage.dom_id}"))

      expect(page).to have_css("tr[id^='guest-row-']", count: Guests::Paginate::PER_PAGE + 8)
      expect(page).to have_css("##{Views::GuestGroups::Section.body_dom_id(family)} tr[id^='guest-row-']", count: 3)
      expect(page).to have_no_css("##{Views::Guests::NextPage.dom_id}")
    end
  end
end
