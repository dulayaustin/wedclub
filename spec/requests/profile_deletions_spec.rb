require "rails_helper"

RSpec.describe "Profile deletions", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user)     { create(:user, password: "password123") }
  let!(:account) { create(:account).tap { |record| record.account_users.create!(user: user, owner: true) } }
  let!(:event)   { create(:event, account: account) }

  before do
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "GET /profile_deletion/new" do
    it "lists the accounts that will be deleted" do
      get new_profile_deletion_path, headers: { "Turbo-Frame" => Views::Users::DeletionForm.frame_id }
      expect(response.body).to include(ERB::Util.html_escape(account.name))
      expect(response.body).to include("Permanently delete my account")
    end

    it "asks for an ownership transfer instead of the form when the owned account is shared" do
      account.account_users.create!(user: create(:user))
      get new_profile_deletion_path, headers: { "Turbo-Frame" => Views::Users::DeletionForm.frame_id }
      expect(response.body).to include("Transfer ownership first")
      expect(response.body).not_to include("Permanently delete my account")
    end
  end

  describe "POST /profile_deletion" do
    let(:params) { { profile_deletion: { password: "password123", confirmation: "DELETE" } } }

    it "deletes the user and owned account, signs out and redirects home over turbo stream" do
      post profile_deletion_path, params: params, as: :turbo_stream

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('action="redirect"')
      expect(User.exists?(user.id)).to be(false)
      expect(Account.exists?(account.id)).to be(false)
      expect(flash[:notice]).to eq("Your account has been deleted.")

      get event_path(event)
      expect(response).to redirect_to(new_user_session_path)
    end

    it "redirects to the home page for a plain html submission" do
      post profile_deletion_path, params: params
      expect(response).to redirect_to(root_path)
    end

    it "re-renders the form with an error for a wrong password" do
      post profile_deletion_path, params: { profile_deletion: { password: "nope", confirmation: "DELETE" } }, as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Incorrect password.")
      expect(User.exists?(user.id)).to be(true)
    end
  end

  it "routes Devise's registration destroy away from deleting the user" do
    delete user_registration_path
    expect(response).to have_http_status(:redirect)
    expect(User.exists?(user.id)).to be(true)
  end
end
