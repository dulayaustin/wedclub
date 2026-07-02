require 'rails_helper'

RSpec.describe "SupplierCategories", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account) }
  let!(:supplier_category) { create(:supplier_category, name: "Florists") }

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "GET /supplier_categories" do
    it "returns http success" do
      get supplier_categories_path
      expect(response).to have_http_status(:success)
    end
  end

  describe "POST /supplier_categories" do
    context "with valid params" do
      it "creates a supplier category and redirects to index" do
        expect {
          post supplier_categories_path,
               params: { supplier_category: { name: "Photographers", status: "active" } }
        }.to change(SupplierCategory, :count).by(1)

        expect(response).to redirect_to(supplier_categories_path)
      end
    end

    context "with invalid params" do
      it "redirects on missing name" do
        post supplier_categories_path,
             params: { supplier_category: { name: "", status: "active" } }
        expect(response).to redirect_to(supplier_categories_path)
      end

      it "redirects on duplicate name" do
        post supplier_categories_path,
             params: { supplier_category: { name: "Florists", status: "active" } }
        expect(response).to redirect_to(supplier_categories_path)
      end
    end
  end

  describe "PATCH /supplier_categories/:id" do
    context "with valid params" do
      it "updates the supplier category and redirects to index" do
        patch supplier_category_path(supplier_category),
              params: { supplier_category: { name: "Updated Florists" } }

        expect(response).to redirect_to(supplier_categories_path)
        expect(supplier_category.reload.name).to eq("Updated Florists")
      end
    end

    context "with invalid params" do
      it "redirects on missing name" do
        patch supplier_category_path(supplier_category),
              params: { supplier_category: { name: "" } }
        expect(response).to redirect_to(supplier_categories_path)
      end
    end
  end

  describe "DELETE /supplier_categories/:id" do
    it "destroys the supplier category and redirects to index" do
      expect {
        delete supplier_category_path(supplier_category)
      }.to change(SupplierCategory, :count).by(-1)

      expect(response).to redirect_to(supplier_categories_path)
    end
  end

  describe "as a non-owner member" do
    let(:member) { create(:user) }

    before do
      account.account_users.create!(user: member)
      sign_in member
      post account_session_path, params: { account_id: account.id }
    end

    it "cannot view the supplier categories index" do
      get supplier_categories_path
      expect(response).to redirect_to(root_path)
    end

    it "cannot create a supplier category" do
      expect {
        post supplier_categories_path,
             params: { supplier_category: { name: "Photographers", status: "active" } }
      }.not_to change(SupplierCategory, :count)
      expect(response).to redirect_to(root_path)
    end

    it "cannot update a supplier category" do
      patch supplier_category_path(supplier_category),
            params: { supplier_category: { name: "Hacked" } }
      expect(response).to redirect_to(root_path)
      expect(supplier_category.reload.name).to eq("Florists")
    end

    it "cannot delete a supplier category" do
      expect { delete supplier_category_path(supplier_category) }.not_to change(SupplierCategory, :count)
      expect(response).to redirect_to(root_path)
    end
  end

  describe "authentication" do
    before { sign_out user }

    it "redirects unauthenticated requests to sign in" do
      get supplier_categories_path
      expect(response).to redirect_to(new_user_session_path)
    end
  end
end
