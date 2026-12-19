require "rails_helper"

RSpec.describe "Event sidebar", type: :system do
  MENU_LABELS = [ "Overview", "Suppliers", "Venues", "Guests", "Checklists", "Settings", "Sign Out" ].freeze

  let(:user) { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event) { create(:event, account: account) }

  before do
    sign_in_as(user)
    select_account(account)
  end

  describe "collapsed (icon) mode", js: true do
    def sidebar = find("[data-ruby-ui--sidebar-target=sidebar]", visible: :all)

    def style_of(node, property) = node.evaluate_script("getComputedStyle(this).#{property}")

    def tooltip_for(label)
      find("[data-sidebar=menu-item]", text: label, match: :first)
        .find(:xpath, ".//span[@aria-hidden='true']", match: :first, visible: :all)
    end

    def button_for(label)
      find("[data-sidebar=menu-item]", text: label, match: :first).find("[data-sidebar=menu-button]")
    end

    # Headless Chrome reports `hover: none`, so Tailwind's `hover:` rules — which it
    # wraps in `@media (hover: hover)` — never apply here. Assert the reveal selector
    # matches instead; `matches()` ignores media queries but still fails if the tooltip
    # stops being a following sibling of the peer button, or the sidebar isn't collapsed.
    REVEAL_SELECTOR = ':is(:where(.group)[data-collapsible=icon] *):is(:where(.peer\\/menu-button):hover~*)'

    def revealed?(tooltip) = tooltip.evaluate_script("this.matches(#{REVEAL_SELECTOR.to_json})")

    def collapse_sidebar
      find("[data-sidebar=rail]").click
      expect(sidebar["data-state"]).to eq("collapsed")
    end

    it "stays collapsed after navigating to another section" do
      collapse_sidebar

      click_link "Checklists"

      expect(page).to have_current_path(checklists_path)
      expect(sidebar["data-state"]).to eq("collapsed")
    end

    it "opens the guests submenu in a flyout" do
      collapse_sidebar

      button_for("Guests").click

      expect(page).to have_css("[role=menuitem]", text: "List")
      expect(page).to have_css("[role=menuitem]", text: "RSVP", exact_text: true)
      expect(page).to have_current_path(event_path(event))

      find("[role=menuitem]", text: "List").click

      expect(page).to have_current_path(guests_path)
      expect(sidebar["data-state"]).to eq("collapsed")

      button_for("Guests").click
      expect(page).to have_css("[role=menuitem][aria-current=page]", text: "List")

      find("[role=menuitem]", text: "RSVP", exact_text: true).click
      expect(page).to have_current_path(rsvp_page_path)
    end

    it "opens the venues submenu in a flyout" do
      collapse_sidebar

      button_for("Venues").click

      expect(page).to have_css("[role=menuitem]", text: "Ceremony")
      expect(page).to have_css("[role=menuitem]", text: "Reception")
      expect(page).to have_current_path(event_path(event))

      find("[role=menuitem]", text: "List").click

      expect(page).to have_current_path(event_venues_path)
      expect(sidebar["data-state"]).to eq("collapsed")

      button_for("Venues").click
      expect(page).to have_css("[role=menuitem][aria-current=page]", text: "List")

      find("[role=menuitem]", text: "Ceremony").click
      expect(page).to have_current_path(event_venue_role_path("ceremony"))
    end

    it "stays collapsed across several full page loads" do
      collapse_sidebar

      [ checklists_path, event_suppliers_path, event_path(event) ].each do |path|
        visit path
        expect(sidebar["data-state"]).to eq("collapsed")
      end
    end

    it "stays expanded when it was never collapsed" do
      click_link "Checklists"

      expect(sidebar["data-state"]).to eq("expanded")
    end

    it "keeps every tooltip hidden until the sidebar is collapsed and the icon hovered" do
      tooltip = tooltip_for("Guests")

      button_for("Guests").hover
      expect(revealed?(tooltip)).to be(false)

      collapse_sidebar
      expect(style_of(tooltip, "display")).to eq("none")

      button_for("Guests").hover
      expect(revealed?(tooltip)).to be(true)
    end

    it "gives every menu icon a tooltip carrying its label" do
      collapse_sidebar

      MENU_LABELS.each do |label|
        tooltip = tooltip_for(label)
        expect(tooltip.text(:all)).to eq(label)

        button_for(label).hover
        expect(revealed?(tooltip)).to be(true)
      end
    end

    it "scrolls the menu when it outgrows a short viewport" do
      resize_window(844, 390)
      visit event_path(event)
      collapse_sidebar

      content = find("[data-sidebar=content]", visible: :all)
      expect(content.evaluate_script("this.scrollHeight > this.clientHeight")).to be(true)

      expect(content.evaluate_script("getComputedStyle(this).overflowY")).to eq("auto")
      expect(content.evaluate_script("this.scrollTop = this.scrollHeight; this.scrollTop")).to be > 0
    end

    it "anchors a collapsed tooltip past the edge of the scrolling rail" do
      resize_window(844, 390)
      visit event_path(event)
      collapse_sidebar

      button_for("Guests").hover

      tooltip = tooltip_for("Guests")
      expect(style_of(tooltip, "position")).to eq("fixed")

      placement = tooltip.evaluate_script(<<~JS)
        (() => {
          const rail = document.querySelector("[data-sidebar=content]").getBoundingClientRect()
          const button = this.previousElementSibling.getBoundingClientRect()
          return {
            left: parseFloat(this.style.left),
            top: parseFloat(this.style.top),
            railRight: rail.right,
            buttonMiddle: button.top + button.height / 2
          }
        })()
      JS

      expect(placement["left"]).to be >= placement["railRight"]
      expect(placement["top"]).to be_within(1).of(placement["buttonMiddle"])
    end

    it "keeps Sign Out reachable" do
      collapse_sidebar

      expect(page).to have_button("Sign Out")

      click_button "Sign Out"

      expect(page).to have_current_path(root_path)
      expect(page).to have_link("Sign In")
    end
  end

  describe "the guests menu", js: true do
    it "only toggles its submenu, which leads to the guest list" do
      visit event_path(event)
      expect(page).to have_no_link("List", exact: true)

      click_button "Guests"
      expect(page).to have_link("List", exact: true)
      expect(page).to have_link("RSVP", exact: true)
      expect(page).to have_current_path(event_path(event))

      click_button "Guests"
      expect(page).to have_no_link("List", exact: true)

      click_button "Guests"
      click_link "List", exact: true
      expect(page).to have_current_path(guests_path)
      expect(page).to have_link("List", exact: true)
    end
  end

  describe "the venues menu", js: true do
    it "only toggles its submenu, which leads to the venue list" do
      visit event_path(event)
      expect(page).to have_no_link("Ceremony")

      click_button "Venues"
      expect(page).to have_link("List", exact: true)
      expect(page).to have_link("Ceremony")
      expect(page).to have_link("Reception")
      expect(page).to have_current_path(event_path(event))

      click_button "Venues"
      expect(page).to have_no_link("Ceremony")

      click_button "Venues"
      click_link "List", exact: true
      expect(page).to have_current_path(event_venues_path)
      expect(page).to have_css("[data-sidebar=menu-sub-button][data-active=true]", text: "List")
    end

    it "marks only the venue as current on its page, not the list" do
      venue = create(:event_venue, event: event, role: :ceremony)

      visit event_venue_path(venue)

      expect(page).to have_css("[data-sidebar=menu-sub-button][data-active=true]", text: "Ceremony")
      expect(page).to have_no_css("[data-sidebar=menu-sub-button][data-active=true]", text: "List")
    end
  end

  describe "the toggle button", js: true do
    def trigger = find("[data-sidebar=trigger]", visible: :all)

    it "is hidden on desktop, where the rail collapses the sidebar instead" do
      resize_window(1280, 800)
      visit event_path(event)

      expect(trigger).not_to be_visible
      expect(find("[data-sidebar=rail]")).to be_visible
    end

    it "is visible on mobile, where it opens the sidebar sheet" do
      resize_window(500, 800)
      visit event_path(event)

      expect(trigger).to be_visible

      trigger.click

      expect(page).to have_css("[data-mobile=true]", visible: true)
    end

    it "drops the open drawer before Turbo caches the page, so no preview render replays it" do
      resize_window(500, 800)
      visit event_path(event)

      trigger.click
      expect(page).to have_css("[data-mobile=true]", visible: true)

      page.execute_script("document.dispatchEvent(new CustomEvent('turbo:before-cache'))")

      expect(page).to have_no_css("[data-mobile=true] [data-sidebar=content]", visible: :all)
    end
  end

  describe "expanded mode" do
    before { visit event_path(event) }

    it "renders Sign Out as a menu button" do
      expect(page).to have_css("[data-sidebar=menu-button]", text: "Sign Out")
    end

    it "signs the user out" do
      click_button "Sign Out"

      expect(page).to have_current_path(root_path)
      expect(page).to have_link("Sign In")
    end
  end
end
