require 'rails_helper'

RSpec.describe "Accounts", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:owner)  { create(:user) }
  let(:member) { create(:user) }
  let(:account) { create(:account) }

  let!(:owner_membership)  { create(:account_user, :owner, account: account, user: owner) }
  let!(:member_membership) { create(:account_user, account: account, user: member) }

  describe "PATCH /accounts/:id" do
    context "when the current user is the owner" do
      before { sign_in owner }

      it "updates the account and redirects home" do
        patch account_path(account), params: { account: { name: "Renamed" } }

        expect(response).to redirect_to(root_path)
        expect(account.reload.name).to eq("Renamed")
      end

      it "escapes the account name in the modal subtext stream" do
        patch account_path(account),
              params: { account: { name: "<img src=x onerror=alert(1)>" } },
              as: :turbo_stream

        subtext = response.body[/<turbo-stream[^>]*target="settings-account-name".*?<\/turbo-stream>/m]

        expect(subtext).to be_present
        expect(subtext).to include("&lt;img src=x onerror=alert(1)&gt;")
        expect(subtext).not_to include("<img src=x")
      end
    end

    context "when the current user is a non-owner member" do
      before { sign_in member }

      it "is forbidden and does not update the account" do
        original_name = account.name
        patch account_path(account), params: { account: { name: "Hacked" } }

        expect(response).to redirect_to(root_path)
        expect(account.reload.name).to eq(original_name)
      end
    end
  end

  describe "POST /accounts/:id/transfer_ownership" do
    context "when the current user is the owner" do
      before { sign_in owner }

      it "transfers ownership and redirects home" do
        post transfer_ownership_account_path(account), params: { user_id: member.id }

        expect(response).to redirect_to(root_path)
        expect(account.owner).to eq(member)
      end

      it "redirects with an alert when the target is not a member" do
        stranger = create(:user)
        post transfer_ownership_account_path(account), params: { user_id: stranger.id }

        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to be_present
        expect(account.owner).to eq(owner)
      end
    end

    context "when the current user is a non-owner member" do
      before { sign_in member }

      it "is forbidden and does not transfer ownership" do
        post transfer_ownership_account_path(account), params: { user_id: member.id }

        expect(response).to redirect_to(root_path)
        expect(account.owner).to eq(owner)
      end
    end

    context "when the current user is not a member" do
      before { sign_in create(:user) }

      it "cannot find the account" do
        post transfer_ownership_account_path(account), params: { user_id: member.id }

        expect(response).to have_http_status(:not_found)
        expect(account.owner).to eq(owner)
      end
    end
  end
end
