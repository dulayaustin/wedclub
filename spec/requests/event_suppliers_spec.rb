require "rails_helper"

RSpec.describe "EventSuppliers", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user)             { create(:user) }
  let!(:account)         { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)           { create(:event, account: account) }
  let!(:event_supplier)  { create(:event_supplier, event: event, name: "Bloom Florists", actual_cost: 20_000) }

  before do
    sign_in user
    # Sets both account and event session (AccountSessionsController picks account.events.first)
    post account_session_path, params: { account_id: account.id }
  end

  def frame_headers(frame_id)
    { headers: { "Turbo-Frame" => frame_id } }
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

  describe "GET /event_suppliers" do
    it "requires authentication" do
      sign_out user
      get event_suppliers_path
      expect(response).to redirect_to(new_user_session_path)
    end

    it "returns http success" do
      get event_suppliers_path
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /event_suppliers — sheet frames" do
    it "renders sheet triggers as lazy turbo frames instead of inline forms" do
      get event_suppliers_path

      expect(response.body).to include(%(src="#{edit_event_supplier_path(event_supplier)}"))
      expect(response.body).not_to include(%(id="#{Views::EventSuppliers::Form.dom_id(event_supplier)}"))
    end

    it "keeps the relocated action sheets off the row and on the show page" do
      get event_suppliers_path

      expect(response.body).not_to include(%(src="#{event_supplier_contact_persons_path(event_supplier)}"))
      expect(response.body).not_to include(%(src="#{event_supplier_packages_path(event_supplier)}"))

      get event_supplier_path(event_supplier)

      expect(response.body).to include(%(src="#{event_supplier_contact_persons_path(event_supplier)}"))
      expect(response.body).to include(%(src="#{event_supplier_packages_path(event_supplier)}"))
    end

    it "keeps the index query count flat as suppliers are added" do
      create_list(:event_supplier, 2, :booked, event: event)

      baseline = count_queries { get event_suppliers_path }

      create_list(:event_supplier, 8, :booked, event: event).each do |supplier|
        create(:payment_term, payable: supplier)
        create(:contact_person, :with_channels, contactable: supplier)
      end

      expect(count_queries { get event_suppliers_path }).to eq(baseline)
    end
  end

  describe "GET /event_suppliers/new" do
    let(:frame_id) { Views::EventSuppliers::Form.frame_id(EventSupplier.new) }

    it "renders the add form inside its turbo frame without page chrome" do
      get new_event_supplier_path, **frame_headers(frame_id)

      expect(response).to have_http_status(:success)
      expect(response.body).to include(%(<turbo-frame id="#{frame_id}">))
      expect(response.body).to include(%(id="#{Views::EventSuppliers::Form.dom_id(EventSupplier.new)}"))
      expect(response.body).not_to include("<html")
    end

    it "is not reachable as a plain html navigation" do
      get new_event_supplier_path

      expect(response).to redirect_to(event_suppliers_path)
    end
  end

  describe "GET /event_suppliers/:id/edit" do
    let(:frame_id) { Views::EventSuppliers::Form.frame_id(event_supplier) }

    it "renders the edit form inside its turbo frame" do
      get edit_event_supplier_path(event_supplier), **frame_headers(frame_id)

      expect(response).to have_http_status(:success)
      expect(response.body).to include(%(<turbo-frame id="#{frame_id}">))
      expect(response.body).to include("Bloom Florists")
    end

    it "is not reachable as a plain html navigation" do
      get edit_event_supplier_path(event_supplier)

      expect(response).to redirect_to(event_suppliers_path)
    end

    it "redirects for a supplier belonging to another event" do
      other = create(:event_supplier)

      get edit_event_supplier_path(other), **frame_headers(frame_id)

      expect(response).to redirect_to(event_suppliers_path)
    end
  end

  describe "sheet frame panels" do
    let!(:booked) { create(:event_supplier, :booked, event: event, name: "Lumen Studios") }

    it "serves the contract panel" do
      frame_id = Views::Shared::ContractForm.frame_id(booked)

      get event_supplier_contracts_path(booked), **frame_headers(frame_id)

      expect(response).to have_http_status(:success)
      expect(response.body).to include(%(<turbo-frame id="#{frame_id}">))
      expect(response.body).to include("Payment Terms")
    end

    it "serves the packages panel" do
      frame_id = Views::Shared::PackagesForm.frame_id(booked)

      get event_supplier_packages_path(booked), **frame_headers(frame_id)

      expect(response).to have_http_status(:success)
      expect(response.body).to include(%(<turbo-frame id="#{frame_id}">))
    end

    it "serves the contact persons panel" do
      create(:contact_person, contactable: booked, name: "Rina Cruz")
      frame_id = Views::Shared::ContactPersonsList.frame_id(booked)

      get event_supplier_contact_persons_path(booked), **frame_headers(frame_id)

      expect(response).to have_http_status(:success)
      expect(response.body).to include(%(<turbo-frame id="#{frame_id}">))
      expect(response.body).to include("Rina Cruz")
    end

    it "redirects a panel request for a supplier belonging to another event" do
      other = create(:event_supplier)

      get event_supplier_contracts_path(other),
          **frame_headers(Views::Shared::ContractForm.frame_id(other))

      expect(response).to redirect_to(event_suppliers_path)
    end

    it "is not reachable as a plain html navigation" do
      get event_supplier_contracts_path(booked)
      expect(response).to redirect_to(event_supplier_path(booked))

      get event_supplier_packages_path(booked)
      expect(response).to redirect_to(event_supplier_path(booked))

      get event_supplier_contact_persons_path(booked)
      expect(response).to redirect_to(event_path(event))
    end
  end

  describe "GET /event_suppliers — sorting" do
    let!(:cakes)   { create(:supplier_category, event: event, name: "Cakes") }
    let!(:apparel) { create(:supplier_category, event: event, name: "Apparel") }

    let!(:oldest) do
      create(:event_supplier, event: event, name: "Zenith Cakes",
                              supplier_category: cakes, actual_cost: 5_000,
                              status: :cancelled, created_at: 3.days.ago)
    end
    let!(:middle) do
      create(:event_supplier, event: event, name: "Apex Gowns",
                              supplier_category: apparel, actual_cost: 90_000,
                              status: :booked, booked_at: 2.days.ago, created_at: 2.days.ago)
    end
    let!(:newest) do
      create(:event_supplier, event: event, name: "Midway Lights",
                              supplier_category: nil, actual_cost: nil,
                              status: :prospective, created_at: 1.day.ago)
    end

    before { event_supplier.destroy }

    def order_of(*names)
      names.map { |name| response.body.index(name) }
    end

    def expect_order(*names)
      positions = order_of(*names)
      expect(positions).to all(be_present)
      expect(positions).to eq(positions.sort)
    end

    it "defaults to newest first" do
      get event_suppliers_path
      expect_order("Midway Lights", "Apex Gowns", "Zenith Cakes")
    end

    it "sorts by name ascending" do
      get event_suppliers_path(sort: "name", direction: "asc")
      expect_order("Apex Gowns", "Midway Lights", "Zenith Cakes")
    end

    it "sorts by name descending" do
      get event_suppliers_path(sort: "name", direction: "desc")
      expect_order("Zenith Cakes", "Midway Lights", "Apex Gowns")
    end

    it "sorts by cost descending with blank costs last" do
      get event_suppliers_path(sort: "cost", direction: "desc")
      expect_order("Apex Gowns", "Zenith Cakes", "Midway Lights")
    end

    it "sorts by cost ascending with blank costs still last" do
      get event_suppliers_path(sort: "cost", direction: "asc")
      expect_order("Zenith Cakes", "Apex Gowns", "Midway Lights")
    end

    it "sorts by category name with uncategorised suppliers last" do
      get event_suppliers_path(sort: "category", direction: "asc")
      expect_order("Apex Gowns", "Zenith Cakes", "Midway Lights")
    end

    it "sorts by status in lifecycle order" do
      get event_suppliers_path(sort: "status", direction: "asc")
      expect_order("Midway Lights", "Apex Gowns", "Zenith Cakes")
    end

    it "marks only the active column with aria-sort and offers the opposite direction" do
      get event_suppliers_path(sort: "name", direction: "asc")

      expect(response.body.scan('aria-sort="ascending"').size).to eq(1)
      expect(response.body.scan('aria-sort="none"').size).to eq(3)
      expect(response.body).to include(%(href="#{event_suppliers_path(sort: "name", direction: "desc")}"))
      expect(response.body).to include(%(href="#{event_suppliers_path(sort: "cost", direction: "asc")}"))
    end

    it "ignores an unpermitted sort column and falls back to newest first" do
      get event_suppliers_path(sort: "notes; DROP TABLE event_suppliers", direction: "asc")

      expect(response).to have_http_status(:success)
      expect_order("Midway Lights", "Apex Gowns", "Zenith Cakes")
    end

    it "remembers the chosen sort on a later visit without params" do
      get event_suppliers_path(sort: "name", direction: "asc")
      expect_order("Apex Gowns", "Midway Lights", "Zenith Cakes")

      get event_suppliers_path

      expect_order("Apex Gowns", "Midway Lights", "Zenith Cakes")
      expect(response.body).to include('aria-sort="ascending"')
    end

    it "replaces the remembered sort when another column is chosen" do
      get event_suppliers_path(sort: "name", direction: "asc")
      get event_suppliers_path(sort: "cost", direction: "desc")

      get event_suppliers_path

      expect_order("Apex Gowns", "Zenith Cakes", "Midway Lights")
    end

    it "persists the sort on the user and survives a new session" do
      get event_suppliers_path(sort: "name", direction: "asc")

      expect(user.reload.sort_preference("event_suppliers"))
        .to eq({ "column" => "name", "direction" => "asc" })

      reset!
      sign_in user
      post account_session_path, params: { account_id: account.id }
      get event_suppliers_path

      expect_order("Apex Gowns", "Midway Lights", "Zenith Cakes")
    end

    it "does not leak one user's sort preference to another" do
      get event_suppliers_path(sort: "name", direction: "asc")

      other_user = create(:user)
      account.account_users.create!(user: other_user)
      reset!
      sign_in other_user
      post account_session_path, params: { account_id: account.id }
      get event_suppliers_path

      expect_order("Midway Lights", "Apex Gowns", "Zenith Cakes")
      expect(other_user.reload.sort_preferences).to eq({})
    end

    it "clears the saved preference when the reset link is followed" do
      get event_suppliers_path(sort: "name", direction: "asc")
      expect(user.reload.sort_preferences).to be_present

      get event_suppliers_path(sort: "none")

      expect(user.reload.sort_preferences).to eq({})
      expect_order("Midway Lights", "Apex Gowns", "Zenith Cakes")
      expect(response.body.scan('aria-sort="none"').size).to eq(4)
    end

    it "offers the reset link once the active column is descending" do
      get event_suppliers_path(sort: "name", direction: "desc")

      expect(response.body).to include(%(href="#{event_suppliers_path(sort: "none")}"))
    end

    it "does not let a speculative prefetch overwrite the saved sort" do
      get event_suppliers_path(sort: "name", direction: "asc")
      expect(user.reload.sort_preference("event_suppliers"))
        .to eq({ "column" => "name", "direction" => "asc" })

      get event_suppliers_path(sort: "name", direction: "desc"),
          headers: { "X-Sec-Purpose" => "prefetch" }

      expect(response).to have_http_status(:success)
      expect(user.reload.sort_preference("event_suppliers"))
        .to eq({ "column" => "name", "direction" => "asc" })
    end

    it "does not let a speculative prefetch clear the saved sort" do
      get event_suppliers_path(sort: "name", direction: "asc")

      get event_suppliers_path(sort: "none"), headers: { "X-Sec-Purpose" => "prefetch" }

      expect(user.reload.sort_preference("event_suppliers"))
        .to eq({ "column" => "name", "direction" => "asc" })
    end

    it "still renders the requested sort for a prefetch request" do
      get event_suppliers_path(sort: "name", direction: "asc"),
          headers: { "X-Sec-Purpose" => "prefetch" }

      expect_order("Apex Gowns", "Midway Lights", "Zenith Cakes")
    end

    it "opts the sort headings out of turbo prefetching" do
      get event_suppliers_path

      sort_heading_links = Nokogiri::HTML(response.body).css("th[aria-sort] a")

      expect(sort_heading_links.size).to eq(4)
      expect(sort_heading_links.map { |link| link["data-turbo-prefetch"] }).to all(eq("false"))
    end

    it "does not save a preference for a visit with no sort params" do
      get event_suppliers_path

      expect(user.reload.sort_preferences).to eq({})
    end

    it "ignores an unpermitted direction" do
      get event_suppliers_path(sort: "name", direction: "asc; DROP TABLE event_suppliers")

      expect(response).to have_http_status(:success)
      expect_order("Zenith Cakes", "Midway Lights", "Apex Gowns")
    end
  end

  describe "GET /event_suppliers/:id — attachment previews" do
    def attach_contract(filename:, content_type:)
      event_supplier.contracts.attach(
        io: StringIO.new("fake-bytes"), filename: filename, content_type: content_type
      )
    end

    it "renders an inline PDF viewer with open and download links for pdf contracts" do
      attach_contract(filename: "contract.pdf", content_type: "application/pdf")

      get event_supplier_path(event_supplier)

      expect(response.body).to match(/<iframe[^>]+data-pdf-preview-target="viewer"/)
      expect(response.body).to match(/data-pdf-preview-target="fallback"/)
      expect(response.body).to include("Open contract.pdf")
      expect(response.body).to include("Download contract.pdf")
    end

    it "renders the PDF viewer for alternate pdf content types" do
      attach_contract(filename: "contract.pdf", content_type: "application/x-pdf")

      get event_supplier_path(event_supplier)

      expect(response.body).to match(/<iframe[^>]+data-pdf-preview-target="viewer"/)
    end

    it "renders the PDF viewer when a pdf is stored with a generic content type" do
      attach_contract(filename: "contract.pdf", content_type: "application/octet-stream")

      get event_supplier_path(event_supplier)

      expect(response.body).to match(/<iframe[^>]+data-pdf-preview-target="viewer"/)
    end

    it "renders a download card for non-previewable contracts" do
      attach_contract(filename: "contract.docx",
                      content_type: "application/vnd.openxmlformats-officedocument.wordprocessingml.document")

      get event_supplier_path(event_supplier)

      expect(response.body).to include("contract.docx")
      expect(response.body).not_to match(/<iframe[^>]+contract\.docx/)
      expect(response.body).not_to match(/<img[^>]+contract\.docx/)
    end

    it "renders a preview for each attached package under a single heading" do
      event_supplier.packages.attach(
        { io: StringIO.new("a"), filename: "pkg-a.png", content_type: "image/png" },
        { io: StringIO.new("b"), filename: "pkg-b.pdf", content_type: "application/pdf" }
      )

      get event_supplier_path(event_supplier)

      # The "Packages" preview heading renders once, not per file.
      expect(response.body.scan(%r{mb-1">Packages</p>}).size).to eq(1)
      expect(response.body).to match(/<img[^>]+pkg-a\.png/)
      expect(response.body).to match(/<iframe[^>]+pkg-b\.pdf/)
    end

    it "omits the preview markup when nothing is attached" do
      get event_supplier_path(event_supplier)

      expect(response).to have_http_status(:success)
      expect(response.body).not_to match(%r{mb-1">Contract</p>})
      expect(response.body).not_to match(%r{mb-1">Packages</p>})
      expect(response.body).not_to match(/<iframe/)
    end
  end

  describe "GET /event_suppliers/:id — recorded payment rows" do
    it "carries the paid date on a green banknotes icon instead of inline text" do
      booked_supplier = create(:event_supplier, :booked, event: event, name: "Bloom Catering")
      create(:remittance, payable: booked_supplier, amount: 2_000, paid_at: Date.new(2026, 11, 3))

      get event_supplier_path(booked_supplier)

      expect(response.body).to match(/<svg[^>]+text-success/)
      expect(response.body).to include(%(<span class="sr-only">Paid at Nov 3, 2026</span>))
      expect(response.body.scan("Paid at Nov 3, 2026").size).to eq(2)
    end
  end

  describe "POST /event_suppliers" do
    context "with valid params" do
      it "creates an event_supplier and redirects to its show page" do
        expect {
          post event_suppliers_path, params: { event_supplier: { name: "DJ Max", status: "prospective" } }
        }.to change(EventSupplier, :count).by(1)

        expect(response).to redirect_to(event_supplier_path(EventSupplier.order(:created_at).last))
      end

      it "answers a turbo stream request with a redirect stream to the show page" do
        post event_suppliers_path,
             params:  { event_supplier: { name: "DJ Max", status: "prospective" } },
             headers: { "Accept" => Mime[:turbo_stream].to_s }

        expect(response.body).to include(%(action="redirect"))
        expect(response.body).to include(%(url="#{event_supplier_path(EventSupplier.order(:created_at).last)}"))
        expect(flash[:notice]).to eq("Supplier added.")
      end
    end

    context "with invalid params — blank name" do
      it "redirects (html fallback)" do
        post event_suppliers_path, params: { event_supplier: { name: "" } }
        expect(response).to redirect_to(event_suppliers_path)
      end
    end
  end

  describe "PATCH /event_suppliers/:id" do
    context "with valid params" do
      it "updates the event_supplier and redirects" do
        patch event_supplier_path(event_supplier),
              params: { event_supplier: { name: "Updated Florists" } }

        expect(response).to redirect_to(event_supplier_path(event_supplier))
        expect(event_supplier.reload.name).to eq("Updated Florists")
      end
    end

    context "status change to booked" do
      it "sets booked_at via model callback" do
        patch event_supplier_path(event_supplier),
              params: { event_supplier: { status: "booked" } }

        expect(event_supplier.reload.booked_at).not_to be_nil
      end

      it "honors a user-supplied booked_at" do
        chosen = 5.days.ago.change(usec: 0)
        patch event_supplier_path(event_supplier),
              params: { event_supplier: { status: "booked", booked_at: chosen.iso8601 } }

        expect(event_supplier.reload.booked_at).to be_within(1.second).of(chosen)
      end

      it "falls back to the model default when booked_at is blank" do
        patch event_supplier_path(event_supplier),
              params: { event_supplier: { status: "booked", booked_at: "" } }

        expect(event_supplier.reload.booked_at).to be_within(5.seconds).of(Time.current)
      end
    end

    context "editing booked_at on an already-booked supplier" do
      before { event_supplier.update!(status: :booked) }

      it "updates booked_at without changing status" do
        chosen = 10.days.ago.change(usec: 0)
        patch event_supplier_path(event_supplier),
              params: { event_supplier: { booked_at: chosen.iso8601 } }

        expect(event_supplier.reload.booked_at).to be_within(1.second).of(chosen)
        expect(event_supplier.status).to eq("booked")
      end
    end

    context "with blank name" do
      it "redirects (html fallback)" do
        patch event_supplier_path(event_supplier),
              params: { event_supplier: { name: "" } }
        expect(response).to redirect_to(event_supplier_path(event_supplier))
      end
    end

    context "for a supplier belonging to another event" do
      let(:other_event)   { create(:event, account: account) }
      let!(:other_supplier) { create(:event_supplier, event: other_event, name: "Other Supplier") }

      it "redirects with alert (IDOR protection)" do
        patch event_supplier_path(other_supplier),
              params: { event_supplier: { name: "Hijack" } }
        expect(response).to redirect_to(event_suppliers_path)
        expect(other_supplier.reload.name).to eq("Other Supplier")
      end
    end
  end

  describe "DELETE /event_suppliers/:id" do
    it "destroys the event_supplier and redirects" do
      expect {
        delete event_supplier_path(event_supplier)
      }.to change(EventSupplier, :count).by(-1)

      expect(response).to redirect_to(event_suppliers_path)
    end

    it "answers a show page delete with a redirect stream back to the index" do
      delete event_supplier_path(event_supplier),
             params:  { return_to: "index" },
             headers: { "Accept" => Mime[:turbo_stream].to_s }

      expect(response.body).to include(%(action="redirect"))
      expect(response.body).to include(%(url="#{event_suppliers_path}"))
      expect(flash[:notice]).to eq("Supplier deleted.")
    end

    it "removes the row in place when deleted from the index" do
      delete event_supplier_path(event_supplier),
             headers: { "Accept" => Mime[:turbo_stream].to_s }

      expect(response.body).to include(%(action="remove"))
      expect(response.body).to include(Views::EventSuppliers::Row.dom_id(event_supplier))
      expect(response.body).not_to include(%(action="redirect"))
    end
  end
end
