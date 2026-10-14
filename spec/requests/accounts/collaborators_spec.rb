require 'rails_helper'

RSpec.describe "Accounts::Collaborators", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:owner)   { create(:user) }
  let(:member)  { create(:user) }
  let(:account) { create(:account) }

  let!(:owner_membership)  { create(:account_user, :owner, account: account, user: owner) }
  let!(:member_membership) { create(:account_user, account: account, user: member) }

  describe "POST /accounts/:account_id/collaborators" do
    let(:params) { { account_collaborator_invite: { email: "groom@example.com", role: "groom" } } }

    context "as the owner" do
      before { sign_in owner }

      it "creates an invite and enqueues the email" do
        expect do
          post account_collaborators_path(account), params: params
        end.to change(AccountCollaboratorInvite, :count).by(1)
          .and have_enqueued_mail(AccountCollaboratorMailer, :invite)

        expect(response).to redirect_to(root_path)
      end

      it "stores the chosen access level" do
        post account_collaborators_path(account),
             params: { account_collaborator_invite: { email: "planner@example.com", role: "coordinator", access_level: "limited" } }

        expect(AccountCollaboratorInvite.find_by(email: "planner@example.com")).to be_access_level_limited
      end
    end

    context "as a non-owner member" do
      before { sign_in member }

      it "is forbidden and creates nothing" do
        expect do
          post account_collaborators_path(account), params: params
        end.not_to change(AccountCollaboratorInvite, :count)

        expect(response).to redirect_to(root_path)
      end
    end

    context "as a non-member" do
      before { sign_in create(:user) }

      it "cannot find the account" do
        post account_collaborators_path(account), params: params
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "DELETE /accounts/:account_id/collaborators/:id" do
    let!(:invite) { create(:account_collaborator_invite, account: account, inviter: owner) }

    context "as the owner" do
      before { sign_in owner }

      it "revokes the invite" do
        expect do
          delete account_collaborator_path(account, invite)
        end.to change(AccountCollaboratorInvite, :count).by(-1)
      end
    end

    context "as a non-owner member" do
      before { sign_in member }

      it "is forbidden" do
        expect do
          delete account_collaborator_path(account, invite)
        end.not_to change(AccountCollaboratorInvite, :count)
      end
    end
  end
end
