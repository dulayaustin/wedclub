require 'rails_helper'

RSpec.describe "Settings", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account) }
  let!(:event) { create(:event, account: account) }

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "GET /settings" do
    it "renders the panel inside the settings turbo frame" do
      get settings_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include('id="settings_panel"')
    end

    it "defaults to the profile panel" do
      get settings_path
      expect(response.body).to include('id="profile-details"')
      expect(response.body).to include("profile-settings-form")
    end

    it "falls back to the profile panel for an unknown panel" do
      get settings_path, params: { panel: "nope" }
      expect(response).to have_http_status(:success)
      expect(response.body).to include('id="profile-details"')
    end

    it "renders the email preferences panel with every category subscribed by default" do
      get settings_path, params: { panel: "email_preferences" }

      switches = Nokogiri::HTML(response.body).css('input[type="checkbox"][name="email_subscription[subscribed]"]')
      expect(switches.size).to eq(EmailSubscription.categories.size)
      expect(switches).to all(satisfy { |switch| switch["checked"] })
    end

    it "shows an unsubscribed category as switched off" do
      create(:email_subscription, :unsubscribed, user: user, category: :promotion)

      get settings_path, params: { panel: "email_preferences" }

      switch = Nokogiri::HTML(response.body).at_css("#email-preference-promotion-switch")
      expect(switch["checked"]).to be_nil
    end

    it "renders the account panel" do
      get settings_path, params: { panel: "account" }
      expect(response.body).to include("Account Details")
      expect(response.body).to include("account-settings-form")
    end

    it "renders the members panel" do
      get settings_path, params: { panel: "members" }
      expect(response.body).to include('id="account-members"')
      expect(response.body).to include(ERB::Util.html_escape(user.full_name))
    end

    it "renders the guest categories panel" do
      get settings_path, params: { panel: "guest_categories" }
      expect(response.body).to include('id="guest-categories-table-body"')
      expect(response.body).to include("Family")
    end

    it "renders the entourage tags panel" do
      get settings_path, params: { panel: "entourage_tags" }
      expect(response.body).to include('id="entourage-tags-table-body"')
      expect(response.body).to include("Maid of Honor")
    end

    it "renders the supplier categories panel" do
      get settings_path, params: { panel: "supplier_categories" }
      expect(response.body).to include('id="supplier-categories-table-body"')
      expect(response.body).to include("Florist")
    end

    it "renders the switch account panel with a select form that breaks out of the frame" do
      other = create(:account)
      other.account_users.create!(user: user, owner: true)

      get settings_path, params: { panel: "switch_account" }

      expect(response.body).to include("settings-account-#{other.id}")
      expect(response.body).to include('data-turbo-frame="_top"')
    end
  end

  describe "as a non-owner member" do
    let(:member) { create(:user) }

    before do
      account.account_users.create!(user: member)
      sign_in member
      post account_session_path, params: { account_id: account.id }
    end

    it "sees read-only account details instead of the edit form" do
      get settings_path, params: { panel: "account" }

      expect(response).to have_http_status(:success)
      expect(response.body).not_to include("account-settings-form")
      expect(response.body).to include("Only the account owner can change these.")
    end
  end

  describe "authentication" do
    before { sign_out user }

    it "redirects unauthenticated requests to sign in" do
      get settings_path
      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe "without a selected account" do
    before { delete account_session_path }

    it "redirects to the landing page" do
      get settings_path
      expect(response).to redirect_to(root_path)
    end
  end
end
