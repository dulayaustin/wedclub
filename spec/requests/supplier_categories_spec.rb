require 'rails_helper'

RSpec.describe "SupplierCategories", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account) }
  let!(:event) { create(:event, account: account) }
  # Event auto-creates the SupplierCategory::DEFAULT_CATEGORIES via after_create callback
  let(:supplier_category) { event.supplier_categories.find_by!(name: "Florist") }

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "GET the supplier categories settings panel" do
    it "returns http success" do
      get settings_path(panel: "supplier_categories")
      expect(response).to have_http_status(:success)
    end
  end

  describe "POST /supplier_categories" do
    context "with valid params" do
      it "creates a supplier category scoped to the event and redirects home" do
        expect {
          post supplier_categories_path,
               params: { supplier_category: { name: "Photographers" } }
        }.to change { event.supplier_categories.count }.by(1)

        expect(response).to redirect_to(event_path(event))
      end
    end

    context "with invalid params" do
      it "redirects on missing name" do
        post supplier_categories_path,
             params: { supplier_category: { name: "" } }
        expect(response).to redirect_to(event_path(event))
      end

      it "redirects on a name already used in the event" do
        post supplier_categories_path,
             params: { supplier_category: { name: "Florist" } }
        expect(response).to redirect_to(event_path(event))
      end
    end
  end

  describe "PATCH /supplier_categories/:id" do
    context "with valid params" do
      it "updates the supplier category and redirects home" do
        patch supplier_category_path(supplier_category),
              params: { supplier_category: { name: "Floral Designers" } }

        expect(response).to redirect_to(event_path(event))
        expect(supplier_category.reload.name).to eq("Floral Designers")
      end
    end

    context "with invalid params" do
      it "redirects on missing name" do
        patch supplier_category_path(supplier_category),
              params: { supplier_category: { name: "" } }
        expect(response).to redirect_to(event_path(event))
      end
    end
  end

  describe "DELETE /supplier_categories/:id" do
    it "destroys the supplier category and redirects home" do
      supplier_category # ensure it exists before counting
      expect {
        delete supplier_category_path(supplier_category)
      }.to change { event.supplier_categories.count }.by(-1)

      expect(response).to redirect_to(event_path(event))
    end
  end

  describe "scoping to the current event" do
    let(:other_account) { create(:account) }
    let(:other_event) { create(:event, account: other_account) }
    let(:other_category) { other_event.supplier_categories.find_by!(name: "Florist") }

    it "cannot update a category belonging to another event" do
      patch supplier_category_path(other_category),
            params: { supplier_category: { name: "Hijacked" } }

      expect(response).to redirect_to(event_path(event))
      expect(other_category.reload.name).to eq("Florist")
    end
  end

  describe "as a non-owner member" do
    let(:member) { create(:user) }

    before do
      account.account_users.create!(user: member)
      sign_in member
      post account_session_path, params: { account_id: account.id }
    end

    it "can view the supplier categories settings panel" do
      get settings_path(panel: "supplier_categories")
      expect(response).to have_http_status(:success)
    end

    it "can create a supplier category" do
      expect {
        post supplier_categories_path,
             params: { supplier_category: { name: "Photographers" } }
      }.to change { event.supplier_categories.count }.by(1)
    end
  end

  describe "authentication" do
    before { sign_out user }

    it "redirects unauthenticated requests to sign in" do
      get settings_path(panel: "supplier_categories")
      expect(response).to redirect_to(new_user_session_path)
    end
  end
end
