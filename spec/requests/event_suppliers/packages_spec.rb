require "rails_helper"

RSpec.describe "EventSuppliers::Packages", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user)            { create(:user) }
  let!(:account)        { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)          { create(:event, account: account) }
  let!(:event_supplier) { create(:event_supplier, event: event, name: "Bloom Florists", actual_cost: 20_000) }

  before do
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  def upload(filename = "package.png")
    Rack::Test::UploadedFile.new(StringIO.new("fake-bytes"), "image/png", original_filename: filename)
  end

  def upload_pdf(filename = "package.pdf")
    Rack::Test::UploadedFile.new(StringIO.new("%PDF-1.4"), "application/pdf", original_filename: filename)
  end

  describe "POST /event_suppliers/:event_supplier_id/packages" do
    it "attaches multiple files and refreshes the attachment region for the submitting form" do
      post event_supplier_packages_path(event_supplier),
        params:  { event_supplier: { packages: [ upload("a.png"), upload("b.png") ] }, form_id: "custom-form-id" },
        headers: { "Accept" => "text/vnd.turbo-stream.html" }

      expect(response).to have_http_status(:success)
      expect(event_supplier.reload.packages.count).to eq(2)
      expect(response.body).to include(%(id="custom-form-id-attachment"))
      expect(response.body).to include("a.png").and include("b.png")
      expect(response.body).to include("ruby-ui--dialog#open")
    end

    it "appends to existing packages rather than replacing them" do
      event_supplier.packages.attach(io: StringIO.new("bytes"), filename: "existing.png", content_type: "image/png")

      post event_supplier_packages_path(event_supplier),
        params:  { event_supplier: { packages: [ upload("new.png") ] } },
        headers: { "Accept" => "text/vnd.turbo-stream.html" }

      expect(response).to have_http_status(:success)
      expect(event_supplier.reload.packages.map { |package| package.filename.to_s }).to contain_exactly("existing.png", "new.png")
    end

    it "attaches to a prospective supplier that has no actual cost yet" do
      no_cost_supplier = create(:event_supplier, event: event, name: "No Cost Caterer", actual_cost: nil)

      post event_supplier_packages_path(no_cost_supplier),
        params:  { event_supplier: { packages: [ upload_pdf("brochure.pdf") ] }, form_id: "f1" },
        headers: { "Accept" => "text/vnd.turbo-stream.html" }

      expect(response).to have_http_status(:success)
      expect(no_cost_supplier.reload.packages.map { |package| package.filename.to_s }).to eq([ "brochure.pdf" ])
      expect(no_cost_supplier.actual_cost).to be_nil
    end

    it "does not attach anything when submitted with no file" do
      post event_supplier_packages_path(event_supplier),
        params:  { event_supplier: { packages: [ "" ] }, form_id: "f1" },
        headers: { "Accept" => "text/vnd.turbo-stream.html" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(event_supplier.reload.packages).not_to be_attached
      expect(response.body).to include("Please choose a file to upload.")
    end

    it "rejects an upload that would exceed the 5-file limit" do
      5.times do |index|
        event_supplier.packages.attach(io: StringIO.new("bytes"), filename: "f#{index}.png", content_type: "image/png")
      end

      post event_supplier_packages_path(event_supplier),
        params:  { event_supplier: { packages: [ upload("sixth.png") ] }, form_id: "f1" },
        headers: { "Accept" => "text/vnd.turbo-stream.html" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(event_supplier.reload.packages.count).to eq(5)
      expect(response.body).to include("You can upload up to 5 files")
    end
  end

  describe "DELETE /event_suppliers/:event_supplier_id/packages/:id" do
    it "removes a single package, leaving the others" do
      event_supplier.packages.attach(io: StringIO.new("a"), filename: "a.png", content_type: "image/png")
      event_supplier.packages.attach(io: StringIO.new("b"), filename: "b.png", content_type: "image/png")
      target = event_supplier.packages.attachments.find { |attachment| attachment.filename.to_s == "a.png" }

      delete event_supplier_package_path(event_supplier, target.id, form_id: "f1"),
        headers: { "Accept" => "text/vnd.turbo-stream.html" }

      expect(response).to have_http_status(:success)
      expect(event_supplier.reload.packages.map { |package| package.filename.to_s }).to eq([ "b.png" ])
    end
  end
end
