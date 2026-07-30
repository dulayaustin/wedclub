require 'rails_helper'

RSpec.describe "AccountSessions", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user, owner: true) } }

  before { sign_in user }

  describe "GET /account_session" do
    context "with no account selected yet" do
      let!(:event) { create(:event, account: account) }

      it "selects the first account and lands on its first event" do
        get account_session_path

        expect(response).to redirect_to(event_path(event))
        expect(session[:account_id]).to eq(account.id)
        expect(session[:event_id]).to eq(event.id)
      end
    end

    context "with an account already selected" do
      let!(:event) { create(:event, account: account) }
      let!(:other) { create(:account).tap { |a| a.account_users.create!(user: user, owner: true) } }
      let!(:other_event) { create(:event, account: other) }

      before { post account_session_path, params: { account_id: other.id } }

      it "lands on the current account rather than the first one" do
        get account_session_path

        expect(response).to redirect_to(event_path(other_event))
        expect(session[:account_id]).to eq(other.id)
      end
    end

    context "when the account has no event" do
      it "falls back to the accounts index" do
        get account_session_path

        expect(response).to redirect_to(accounts_path)
        expect(session[:account_id]).to eq(account.id)
      end
    end

    context "when the user has no accounts" do
      let(:accountless) { create(:user) }

      before { sign_in accountless }

      it "falls back to the accounts index" do
        get account_session_path
        expect(response).to redirect_to(accounts_path)
      end
    end

    context "when not signed in" do
      before { sign_out user }

      it "redirects to sign in" do
        get account_session_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  describe "POST /account_session" do
    let!(:event) { create(:event, account: account) }

    it "selects the account and lands on its first event" do
      post account_session_path, params: { account_id: account.id }

      expect(response).to redirect_to(event_path(event))
      expect(session[:account_id]).to eq(account.id)
      expect(session[:event_id]).to eq(event.id)
    end

    it "does not let a user select an account they are not a member of" do
      other = create(:account)

      post account_session_path, params: { account_id: other.id }

      expect(response).to have_http_status(:not_found)
      expect(session[:account_id]).to be_nil
    end
  end

  describe "DELETE /account_session" do
    it "clears the account and event session" do
      create(:event, account: account)
      post account_session_path, params: { account_id: account.id }

      delete account_session_path

      expect(response).to redirect_to(accounts_path)
      expect(session[:account_id]).to be_nil
      expect(session[:event_id]).to be_nil
    end
  end
end
