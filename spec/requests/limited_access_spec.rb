require "rails_helper"

RSpec.describe "Limited coordinator access", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:bride)       { create(:user) }
  let(:coordinator) { create(:user) }
  let!(:account) do
    create(:account).tap do |record|
      record.account_users.create!(user: bride, role: :bride, owner: true)
      record.account_users.create!(user: coordinator, role: :coordinator, access_level: :limited)
    end
  end
  let!(:event) { create(:event, account: account) }

  let!(:event_supplier)    { create(:event_supplier, :booked, event: event, name: "Bloom Florists", actual_cost: 48_250) }
  let!(:event_venue)       { create(:event_venue, :booked, event: event, booked_at: Time.current, actual_cost: 91_750) }
  let!(:payment_term)      { create(:payment_term, :fixed, payable: event_supplier) }
  let!(:remittance)        { create(:remittance, payable: event_supplier) }
  let!(:contact_person)    { create(:contact_person, contactable: event_supplier, name: "Rosa Reyes") }
  let!(:guest)             { create(:guest, event: event) }
  let!(:guest_category)    { event.guest_categories.first || create(:guest_category, event: event) }
  let!(:supplier_category) { event.supplier_categories.first }
  let!(:entourage_tag)     { event.entourage_tags.first }
  let!(:budget_item)       { create(:budget_item, event: event) }
  let!(:cancelled_supplier) { create(:event_supplier, :cancelled, event: event, name: "Dropped Caterer") }
  let!(:cancelled_venue)    { create(:event_venue, :cancelled, event: event, role: :reception, name: "Old Garden Hall") }

  def sign_in_as(user)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  def frame_headers = { "Turbo-Frame" => "panel" }

  def restricted_requests
    {
      "budget plan"               => [ :get,    budget_plan_path ],
      "budget plan edit"          => [ :get,    edit_budget_plan_path, frame_headers ],
      "budget plan update"        => [ :patch,  budget_plan_path ],
      "budget item new"           => [ :get,    new_budget_item_path, frame_headers ],
      "budget item create"        => [ :post,   budget_items_path ],
      "budget item destroy"       => [ :delete, budget_item_path(budget_item) ],
      "financial report"          => [ :get,    financial_report_path ],
      "supplier new"              => [ :get,    new_event_supplier_path, frame_headers ],
      "supplier edit"             => [ :get,    edit_event_supplier_path(event_supplier), frame_headers ],
      "supplier create"           => [ :post,   event_suppliers_path ],
      "supplier update"           => [ :patch,  event_supplier_path(event_supplier) ],
      "supplier destroy"          => [ :delete, event_supplier_path(event_supplier) ],
      "supplier contract"         => [ :get,    event_supplier_contracts_path(event_supplier), frame_headers ],
      "supplier packages"         => [ :get,    event_supplier_packages_path(event_supplier), frame_headers ],
      "supplier contacts"         => [ :get,    event_supplier_contact_persons_path(event_supplier), frame_headers ],
      "supplier payment term"     => [ :post,   event_supplier_payment_terms_path(event_supplier) ],
      "supplier payment terms"    => [ :get,    event_supplier_payment_terms_path(event_supplier), frame_headers ],
      "venue payment terms"       => [ :get,    event_venue_payment_terms_path(event_venue), frame_headers ],
      "term remittance"           => [ :post,   payment_term_remittances_path(payment_term) ],
      "venue new"                 => [ :get,    new_event_venue_path, frame_headers ],
      "venue edit"                => [ :get,    edit_event_venue_path(event_venue), frame_headers ],
      "venue create"              => [ :post,   event_venues_path ],
      "venue update"              => [ :patch,  event_venue_path(event_venue) ],
      "venue destroy"             => [ :delete, event_venue_path(event_venue) ],
      "venue contract"            => [ :get,    event_venue_contracts_path(event_venue), frame_headers ],
      "venue packages"            => [ :get,    event_venue_packages_path(event_venue), frame_headers ],
      "payment term update"       => [ :patch,  payment_term_path(payment_term) ],
      "payment term destroy"      => [ :delete, payment_term_path(payment_term) ],
      "remittance destroy"        => [ :delete, remittance_path(remittance) ],
      "contact person update"     => [ :patch,  contact_person_path(contact_person) ],
      "contact person destroy"    => [ :delete, contact_person_path(contact_person) ],
      "guest new"                 => [ :get,    new_guest_path, frame_headers ],
      "guest edit"                => [ :get,    edit_guest_path(guest), frame_headers ],
      "guest create"              => [ :post,   guests_path ],
      "guest update"              => [ :patch,  guest_path(guest) ],
      "guest destroy"             => [ :delete, guest_path(guest) ],
      "guest reorder"             => [ :patch,  reorder_guests_path ],
      "rsvp page"                 => [ :get,    rsvp_page_path ],
      "rsvp page update"          => [ :patch,  rsvp_page_path ],
      "guest tags edit"           => [ :get,    edit_guest_entourage_tags_path(guest), frame_headers ],
      "guest tags display"        => [ :get,    guest_entourage_tags_path(guest), frame_headers ],
      "guest tags update"         => [ :patch,  guest_entourage_tags_path(guest) ],
      "guest category new"        => [ :get,    new_guest_category_path, frame_headers ],
      "guest category create"     => [ :post,   guest_categories_path ],
      "guest category destroy"    => [ :delete, guest_category_path(guest_category) ],
      "entourage tag new"         => [ :get,    new_entourage_tag_path, frame_headers ],
      "entourage tag edit"        => [ :get,    edit_entourage_tag_path(entourage_tag), frame_headers ],
      "entourage tag create"      => [ :post,   entourage_tags_path ],
      "entourage tag update"      => [ :patch,  entourage_tag_path(entourage_tag) ],
      "entourage tag destroy"     => [ :delete, entourage_tag_path(entourage_tag) ],
      "entourage tag color edit"  => [ :get,    edit_entourage_tag_color_path(entourage_tag), frame_headers ],
      "entourage tag color update" => [ :patch, entourage_tag_color_path(entourage_tag) ],
      "supplier category edit"    => [ :get,    edit_supplier_category_path(supplier_category), frame_headers ],
      "supplier category update"  => [ :patch,  supplier_category_path(supplier_category) ],
      "supplier category destroy" => [ :delete, supplier_category_path(supplier_category) ]
    }
  end

  describe "as a member with limited access" do
    before { sign_in_as(coordinator) }

    it "refuses every restricted endpoint" do
      restricted_requests.each do |label, (verb, path, headers)|
        public_send(verb, path, headers: headers || {})

        expect(response).to redirect_to(event_path(event)), "expected #{label} to be refused"
        expect(flash[:alert]).to eq("You don't have access to that."), "expected #{label} to explain the refusal"
      end
    end

    it "answers turbo stream writes with forbidden" do
      patch guest_path(guest), params: { guest: { rsvp_status: "attending" } }, as: :turbo_stream

      expect(response).to have_http_status(:forbidden)
      expect(guest.reload.rsvp_status).not_to eq("attending")
    end

    it "leaves records untouched" do
      expect { delete event_supplier_path(event_supplier) }.not_to change(EventSupplier, :count)
      expect { delete guest_path(guest) }.not_to change(Guest, :count)
    end

    it "hides Budget and Financial Report from the sidebar" do
      get event_path(event)

      expect(response.body).not_to include(%(href="#{budget_plan_path}"))
      expect(response.body).not_to include(%(href="#{financial_report_path}"))
    end

    it "hides upcoming payments on the overview" do
      get event_path(event)

      expect(response.body).not_to include("Upcoming Payments")
    end

    it "lists suppliers without costs or actions" do
      get event_suppliers_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Bloom Florists")
      expect(response.body).not_to include("48,250")
      expect(response.body).not_to include("Add Supplier")
      expect(response.body).not_to include(edit_event_supplier_path(event_supplier))
    end

    it "shows supplier details and contacts without cost, payments, files or actions" do
      event_supplier.contracts.attach(io: StringIO.new("bytes"), filename: "signed-contract.pdf", content_type: "application/pdf")
      event_supplier.packages.attach(io: StringIO.new("bytes"), filename: "package-menu.png", content_type: "image/png")

      get event_supplier_path(event_supplier)

      expect(response).to have_http_status(:success)
      expect(response.body).to include(ERB::Util.html_escape(contact_person.name))
      expect(response.body).not_to include("Actual Cost")
      expect(response.body).not_to include("48,250")
      expect(response.body).not_to include("Contract &amp; Payment Terms")
      expect(response.body).not_to include("Packages")
      expect(response.body).not_to include("package-menu.png")
      expect(response.body).not_to include("signed-contract.pdf")
      expect(response.body).not_to include(event_supplier_contact_persons_path(event_supplier))
    end

    it "lists venues without costs or actions" do
      get event_venues_path

      expect(response).to have_http_status(:success)
      expect(response.body).not_to include("91,750")
      expect(response.body).not_to include("Assign Venue")
      expect(response.body).not_to include(edit_event_venue_path(event_venue))
    end

    it "shows venue details without cost or actions" do
      get event_venue_path(event_venue)

      expect(response).to have_http_status(:success)
      expect(response.body).not_to include("Actual Cost")
      expect(response.body).not_to include("91,750")
      expect(response.body).not_to include(edit_event_venue_path(event_venue))
    end

    it "lists guests read-only" do
      get guests_path

      row = Nokogiri::HTML(response.body).at_css("##{Views::Guests::Row.dom_id(guest)}")

      expect(response).to have_http_status(:success)
      expect(response.body).not_to include("Add Guest")
      expect(response.body).not_to include(edit_guest_path(guest))
      expect(row.css("button[name='guest[rsvp_status]']")).to be_empty
      expect(row.at_css("[role='img'][aria-label='No reply']")).to be_present
      expect(response.body).not_to include("data-sortable-handle")
    end

    it "shows categories without management actions" do
      get settings_path(panel: "supplier_categories")

      expect(response).to have_http_status(:success)
      expect(response.body).not_to include("Add Category")
      expect(response.body).not_to include(edit_supplier_category_path(supplier_category))
    end

    it "leaves cancelled suppliers and venues out of the lists" do
      get event_suppliers_path
      expect(response.body).to include("Bloom Florists")
      expect(response.body).not_to include("Dropped Caterer")

      get event_venues_path
      expect(response.body).not_to include(ERB::Util.html_escape(cancelled_venue.name))
    end

    it "refuses to open a cancelled supplier or venue" do
      get event_supplier_path(cancelled_supplier)
      expect(response).to redirect_to(event_suppliers_path)

      get event_venue_path(cancelled_venue)
      expect(response).to redirect_to(event_venues_path)
    end

    it "treats a cancelled venue's role as unassigned" do
      get event_venue_role_path("reception")
      expect(response).to have_http_status(:success)
      expect(response.body).to include("No details yet.")

      get event_path(event)
      expect(response.body).to include("Not assigned")
      expect(response.body).not_to include(event_venue_path(cancelled_venue))
      expect(response.body).not_to include("1 cancelled")
    end

    it "keeps checklists editable" do
      get checklists_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include(new_checklist_path)
    end
  end

  describe "as the couple" do
    before { sign_in_as(bride) }

    it "keeps budget, financials and supplier costs" do
      get event_path(event)
      expect(response.body).to include(%(href="#{budget_plan_path}"))
      expect(response.body).to include(%(href="#{financial_report_path}"))

      event_supplier.packages.attach(io: StringIO.new("bytes"), filename: "package-menu.png", content_type: "image/png")

      get event_supplier_path(event_supplier)
      expect(response.body).to include("Actual Cost")
      expect(response.body).to include("package-menu.png")
      expect(response.body).to include(edit_event_supplier_path(event_supplier))

      get budget_plan_path
      expect(response).to have_http_status(:success)
    end

    it "keeps cancelled suppliers and venues" do
      get event_suppliers_path
      expect(response.body).to include("Dropped Caterer")

      get event_venue_path(cancelled_venue)
      expect(response).to have_http_status(:success)
    end
  end

  describe "as a coordinator given full access" do
    before do
      account.account_users.find_by(user: coordinator).update!(access_level: :full)
      sign_in_as(coordinator)
    end

    it "keeps full access" do
      get budget_plan_path
      expect(response).to have_http_status(:success)

      get event_suppliers_path
      expect(response.body).to include("Add Supplier")
    end
  end
end
