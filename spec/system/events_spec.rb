require "rails_helper"

RSpec.describe "Events", type: :system do
  let(:user) { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user, owner: true) } }
  let!(:event) do
    create(:event, account: account, title: "Smith & Jones Wedding",
           event_date: Date.new(2026, 6, 15), theme_description: "Black Tie", hashtag: "#SmithAndJones2026",
           theme_colors: [ { name: "Butter Yellow", hex: "#FAE8A4" }, { name: "Olive Green", hex: "#708238" } ])
  end

  before do
    sign_in_as(user)
    select_account(account) # with 1 event, redirects to event show and sets event session
  end

  describe "GET /events/:id" do
    before { visit event_path(event) }

    it "loads the event show page" do
      expect(page).to have_css("h1", text: "Smith & Jones Wedding")
    end

    it "has an Edit button" do
      expect(page).to have_button("Edit")
    end

    it "displays the event date" do
      expect(page).to have_text("June 15, 2026")
    end

    it "displays the theme" do
      expect(page).to have_text("Black Tie")
    end

    it "displays the named theme colors" do
      expect(page).to have_text("Butter Yellow")
      expect(page).to have_text("Olive Green")
    end

    it "displays the hashtag" do
      expect(page).to have_text("#SmithAndJones2026")
    end

    context "with no optional fields" do
      let!(:event) { create(:event, account: account, title: "Minimal Event", event_date: nil, theme_description: nil) }

      it "renders placeholders instead of the date and theme" do
        visit event_path(event)

        expect(page).to have_css("h1", text: "Minimal Event")
        expect(page).to have_text("Date")
        expect(page).to have_text("—")
        expect(page).not_to have_text("Black Tie")
      end
    end

    describe "overview panels" do
      let!(:ceremony) do
        create(:event_venue, event: event, role: :ceremony, name: "St. Peter's", status: :booked, actual_cost: 50_000)
      end
      let!(:supplier) { create(:event_supplier, event: event, name: "Bloom Florals", status: :booked, actual_cost: 20_000) }

      before { visit event_path(event) }

      it "lists the assigned ceremony venue and prompts for the missing reception" do
        expect(page).to have_link("St. Peter's", href: event_venue_path(ceremony))
        expect(page).to have_link("Not assigned", href: event_venue_role_path("reception"))
      end

      it "shows the supplier roster" do
        expect(page).to have_text("1 booked")
        expect(page).to have_link("View all suppliers →", href: event_suppliers_path)
      end

      it "shows an empty upcoming payments card" do
        expect(page).to have_text("Upcoming Payments")
        expect(page).to have_text("No upcoming payments.")
      end
    end

    describe "upcoming payments" do
      let!(:supplier) { create(:event_supplier, event: event, name: "Bloom Florals", status: :booked, actual_cost: 20_000) }

      before do
        create(:payment_term, :fixed, payable: supplier, description: "Downpayment", amount_value: 5_000, due_date: Date.current + 10)
        visit event_path(event)
      end

      it "lists the supplier, due date and amount" do
        expect(page).to have_link("Bloom Florals", href: event_supplier_path(supplier))
        expect(page).to have_text("Downpayment")
        expect(page).to have_text((Date.current + 10).strftime("%b %-d, %Y"))
        expect(page).to have_text("5,000.00")
        expect(page).not_to have_text("No upcoming payments.")
      end

      it "totals the upcoming payments for the due month" do
        due_month = (Date.current + 10).beginning_of_month

        within("#upcoming-payments-total-#{due_month.strftime('%Y-%m')}") do
          expect(page).to have_text("#{due_month.strftime('%B %Y')} total")
          expect(page).to have_text("5,000.00")
        end
      end

      it "opens the supplier page when any part of the row is clicked", js: true do
        find("tr[data-controller=row-link] td", text: "5,000.00").click

        expect(page).to have_current_path(event_supplier_path(supplier))
      end
    end
  end

  describe "editing from the show page", js: true do
    before { visit event_path(event) }

    it "opens the edit sheet when the Edit button is clicked" do
      click_button "Edit"

      expect(page).to have_css("h3", text: "Edit Event")
      expect(page).to have_field("event_title", with: "Smith & Jones Wedding")
    end

    it "updates the event on success" do
      click_button "Edit"
      fill_in "event_title", with: "Updated Wedding Name"
      within("form#event-edit-form-#{event.id}") { click_button "Save Changes" }

      expect(page).not_to have_css("h3", text: "Edit Event")
    end

    it "updates the theme description and color palette" do
      click_button "Edit"
      fill_in "event_theme_description", with: "Rustic garden\nCandles and wildflowers"
      within("form#event-edit-form-#{event.id}") do
        click_button "Remove Olive Green"
        click_button "Sage Green"
        expect(page).to have_css("[data-theme-palette-target='summary'] span[title='Sage Green (#9CAF88)']")
        expect(page).not_to have_css("[data-theme-palette-target='summary'] span[title^='Olive Green']")
        find("[data-theme-palette-target='customName']").fill_in(with: "Wedding Blush")
        click_button "Add"
        click_button "Save Changes"
      end

      expect(page).not_to have_css("h3", text: "Edit Event")
      expect(page).to have_text("Wedding Blush")
      expect(event.reload.theme_description).to eq("Rustic garden\nCandles and wildflowers")
      expect(event.theme_colors.map { |color| color["name"] }).to eq([ "Butter Yellow", "Sage Green", "Wedding Blush" ])
    end

    it "adds a custom color from a typed hex code" do
      click_button "Edit"
      within("form#event-edit-form-#{event.id}") do
        fill_in "event_theme_color_hex", with: "aa5566"
        expect(find("#event_theme_color_picker").value).to eq("#aa5566")
        find("[data-theme-palette-target='customName']").fill_in(with: "Rose Clay")
        click_button "Add"
        click_button "Save Changes"
      end

      expect(page).not_to have_css("h3", text: "Edit Event")
      expect(event.reload.theme_colors).to include({ "name" => "Rose Clay", "hex" => "#AA5566" })
    end

    context "when the event has no theme yet" do
      let!(:event) { create(:event, account: account, title: "Minimal Event", theme_description: nil) }

      it "collapses the theme section until it is expanded" do
        click_button "Edit"

        expect(page).to have_button("Theme")
        expect(page).not_to have_css("[data-controller='ruby-ui--accordion'][data-ruby-ui--accordion-open-value='true']")

        click_button "Theme"

        expect(page).to have_css("[data-controller='ruby-ui--accordion'][data-ruby-ui--accordion-open-value='true']")
        expect(page).to have_field("event_theme_description", placeholder: "Barong & Filipiniana attire")
      end
    end

    it "keeps the sheet open and shows errors on failure" do
      click_button "Edit"
      fill_in "event_title", with: ""
      within("form#event-edit-form-#{event.id}") { find("input[type=submit], button[type=submit]").click }

      expect(page).to have_css("h3", text: "Edit Event")
    end
  end
end
