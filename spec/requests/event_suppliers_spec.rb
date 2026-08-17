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

  describe "GET /event_suppliers/:id — attachment previews" do
    def attach_contract(filename:, content_type:)
      event_supplier.contracts.attach(
        io: StringIO.new("fake-bytes"), filename: filename, content_type: content_type
      )
    end

    it "embeds an inline PDF viewer with a download fallback for pdf contracts" do
      attach_contract(filename: "contract.pdf", content_type: "application/pdf")

      get event_supplier_path(event_supplier)

      expect(response.body).to match(/<embed[^>]+type="application\/pdf"/)
      expect(response.body).to include("Download contract.pdf")
    end

    it "renders a download card for non-previewable contracts" do
      attach_contract(filename: "contract.docx",
                      content_type: "application/vnd.openxmlformats-officedocument.wordprocessingml.document")

      get event_supplier_path(event_supplier)

      expect(response.body).to include("contract.docx")
      expect(response.body).not_to match(/<embed[^>]+contract\.docx/)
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
      expect(response.body).to match(/<embed[^>]+type="application\/pdf"/)
    end

    it "omits the preview markup when nothing is attached" do
      get event_supplier_path(event_supplier)

      expect(response).to have_http_status(:success)
      expect(response.body).not_to match(%r{mb-1">Contract</p>})
      expect(response.body).not_to match(%r{mb-1">Packages</p>})
      expect(response.body).not_to match(/<embed/)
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
      it "creates an event_supplier and redirects" do
        expect {
          post event_suppliers_path, params: { event_supplier: { name: "DJ Max", status: "prospective" } }
        }.to change(EventSupplier, :count).by(1)

        expect(response).to redirect_to(event_suppliers_path)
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
  end
end
