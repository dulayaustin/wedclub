require 'rails_helper'

RSpec.describe "Venues", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account) }
  let!(:venue) { create(:venue, name: "The Grand Hall", venue_type: :hall) }

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "GET /venues" do
    it "returns http success" do
      get venues_path
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /venues/:id" do
    it "returns http success" do
      get venue_path(venue)
      expect(response).to have_http_status(:success)
    end

    it "returns 404 for a non-existent venue" do
      get venue_path(id: 0)
      expect(response).to redirect_to(venues_path)
    end
  end

  describe "POST /venues" do
    context "with valid params" do
      it "creates a venue and redirects to venues index" do
        expect {
          post venues_path, params: { venue: { name: "Beachside Chapel", venue_type: "church", address_attributes: { city: "Malibu" } } }
        }.to change(Venue, :count).by(1)

        expect(response).to redirect_to(venues_path)
      end
    end

    context "with invalid params" do
      it "redirects on missing name" do
        post venues_path, params: { venue: { name: "", venue_type: "beach" } }
        expect(response).to redirect_to(venues_path)
      end

      it "redirects on missing venue_type" do
        post venues_path, params: { venue: { name: "Some Place", venue_type: "" } }
        expect(response).to redirect_to(venues_path)
      end
    end
  end

  describe "PATCH /venues/:id" do
    context "with valid params" do
      it "updates the venue and redirects to venues index" do
        patch venue_path(venue), params: { venue: { name: "Updated Hall", address_attributes: { city: "New York" } } }

        expect(response).to redirect_to(venues_path)
        expect(venue.reload.name).to eq("Updated Hall")
        expect(venue.address.city).to eq("New York")
      end
    end

    context "with invalid params" do
      it "redirects on missing name" do
        patch venue_path(venue), params: { venue: { name: "" } }
        expect(response).to redirect_to(venues_path)
      end
    end
  end

  describe "DELETE /venues/:id" do
    it "destroys the venue and redirects to venues index" do
      expect {
        delete venue_path(venue)
      }.to change(Venue, :count).by(-1)

      expect(response).to redirect_to(venues_path)
    end
  end

  describe "as a non-owner member" do
    let(:member) { create(:user) }

    before do
      account.account_users.create!(user: member)
      sign_in member
      post account_session_path, params: { account_id: account.id }
    end

    it "cannot view the venues index" do
      get venues_path
      expect(response).to redirect_to(root_path)
    end

    it "cannot view a venue" do
      get venue_path(venue)
      expect(response).to redirect_to(root_path)
    end

    it "cannot create a venue" do
      expect {
        post venues_path, params: { venue: { name: "Beachside Chapel", venue_type: "church" } }
      }.not_to change(Venue, :count)
      expect(response).to redirect_to(root_path)
    end

    it "cannot update a venue" do
      patch venue_path(venue), params: { venue: { name: "Hacked" } }
      expect(response).to redirect_to(root_path)
      expect(venue.reload.name).to eq("The Grand Hall")
    end

    it "cannot delete a venue" do
      expect { delete venue_path(venue) }.not_to change(Venue, :count)
      expect(response).to redirect_to(root_path)
    end
  end

  describe "authentication" do
    before { sign_out user }

    it "redirects unauthenticated requests to sign in" do
      get venues_path
      expect(response).to redirect_to(new_user_session_path)
    end
  end
end
