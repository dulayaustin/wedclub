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

      it "updates the account and redirects to the index" do
        patch account_path(account), params: { account: { name: "Renamed" } }

        expect(response).to redirect_to(accounts_path)
        expect(account.reload.name).to eq("Renamed")
      end
    end

    context "when the current user is a non-owner member" do
      before { sign_in member }

      it "is forbidden and does not update the account" do
        original_name = account.name
        patch account_path(account), params: { account: { name: "Hacked" } }

        expect(response).to redirect_to(account_path(account))
        expect(account.reload.name).to eq(original_name)
      end
    end
  end

  describe "DELETE /accounts/:id" do
    context "when the current user is a non-owner member" do
      before { sign_in member }

      it "is forbidden and does not destroy the account" do
        expect { delete account_path(account) }.not_to change(Account, :count)
        expect(response).to redirect_to(account_path(account))
      end
    end
  end

  describe "POST /accounts/:id/transfer_ownership" do
    context "when the current user is the owner" do
      before { sign_in owner }

      it "transfers ownership and redirects to the account" do
        post transfer_ownership_account_path(account), params: { user_id: member.id }

        expect(response).to redirect_to(account_path(account))
        expect(account.owner).to eq(member)
      end

      it "redirects with an alert when the target is not a member" do
        stranger = create(:user)
        post transfer_ownership_account_path(account), params: { user_id: stranger.id }

        expect(response).to redirect_to(account_path(account))
        expect(flash[:alert]).to be_present
        expect(account.owner).to eq(owner)
      end
    end

    context "when the current user is a non-owner member" do
      before { sign_in member }

      it "is forbidden and does not transfer ownership" do
        post transfer_ownership_account_path(account), params: { user_id: member.id }

        expect(response).to redirect_to(account_path(account))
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
