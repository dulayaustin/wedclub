require 'rails_helper'

RSpec.describe "Collaborations", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:account) { create(:account) }
  let(:owner)   { create(:user) }
  let!(:owner_membership) { create(:account_user, :owner, account: account, user: owner) }

  describe "GET /collaborations/:token" do
    it "renders a pending invite" do
      invite = create(:account_collaborator_invite, account: account, inviter: owner, email: "new@example.com")
      get collaboration_path(token: invite.token)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include(account.name)
    end

    it "shows an unavailable state for an expired invite" do
      invite = create(:account_collaborator_invite, :expired, account: account, inviter: owner, email: "old@example.com")
      get collaboration_path(token: invite.token)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("available")
    end

    it "404s for an unknown token" do
      get collaboration_path(token: "nope")
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /collaborations/:token/accept" do
    context "as a brand-new user" do
      let(:invite) { create(:account_collaborator_invite, account: account, inviter: owner, role: :groom, email: "groom@example.com") }
      let!(:event) { create(:event, account: account) }

      it "creates the user, joins the account, and redirects to the event" do
        expect do
          post accept_collaboration_path(token: invite.token), params: {
            user: { first_name: "Gary", last_name: "Groom", password: "password123", password_confirmation: "password123", terms_accepted: "1" }
          }
        end.to change(User, :count).by(1)

        user = User.find_by(email: "groom@example.com")
        expect(account.account_users.find_by(user: user).role).to eq("groom")
        expect(invite.reload).to be_accepted
        expect(response).to redirect_to(event_path(event))
      end

      it "auto-confirms the invited user without sending a confirmation email" do
        expect do
          post accept_collaboration_path(token: invite.token), params: {
            user: { first_name: "Gary", last_name: "Groom", password: "password123", password_confirmation: "password123", terms_accepted: "1" }
          }
        end.not_to have_enqueued_mail(Devise::Mailer, :confirmation_instructions)

        expect(User.find_by(email: "groom@example.com")).to be_confirmed
      end

      it "requires the new user to accept the terms and privacy policy" do
        expect do
          post accept_collaboration_path(token: invite.token), params: {
            user: { first_name: "Gary", last_name: "Groom", password: "password123", password_confirmation: "password123", terms_accepted: "0" }
          }
        end.not_to change(User, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(invite.reload).not_to be_accepted
      end
    end

    context "as a signed-in user" do
      let(:existing) { create(:user, email: "groom@example.com") }
      let(:invite)   { create(:account_collaborator_invite, account: account, inviter: owner, email: "groom@example.com") }
      let!(:event)   { create(:event, account: account) }

      it "joins the current user to the account and redirects to the event" do
        sign_in existing
        post accept_collaboration_path(token: invite.token)

        expect(account.account_users.exists?(user: existing)).to be(true)
        expect(response).to redirect_to(event_path(event))
      end
    end

    context "with an expired invite" do
      let(:invite) { create(:account_collaborator_invite, :expired, account: account, inviter: owner, email: "late@example.com") }

      it "redirects with an alert and joins no one" do
        post accept_collaboration_path(token: invite.token), params: {
          user: { first_name: "L", last_name: "Late", password: "password123", password_confirmation: "password123" }
        }

        expect(response).to redirect_to(collaboration_path(token: invite.token))
        expect(flash[:alert]).to be_present
      end
    end
  end
end
