require 'rails_helper'

RSpec.describe "Accounts::Members", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:owner)   { create(:user) }
  let(:member)  { create(:user) }
  let(:account) { create(:account) }

  let!(:owner_membership)  { create(:account_user, :owner, account: account, user: owner, role: :bride) }
  let!(:member_membership) { create(:account_user, account: account, user: member, role: :coordinator) }

  def update_access(membership, access_level, **options)
    patch account_member_path(account, membership), params: { account_user: { access_level: access_level } }, **options
  end

  describe "PATCH /accounts/:account_id/members/:id" do
    context "as the owner" do
      before { sign_in owner }

      it "limits a member's access" do
        update_access(member_membership, "limited")

        expect(response).to redirect_to(root_path)
        expect(member_membership.reload).to be_limited_access
      end

      it "restores full access" do
        member_membership.update!(access_level: :limited)

        update_access(member_membership, "full")

        expect(member_membership.reload).not_to be_limited_access
      end

      it "re-renders the members list with a toast over turbo stream" do
        update_access(member_membership, "limited", as: :turbo_stream)

        expect(response.media_type).to eq(Mime[:turbo_stream])
        expect(response.body).to include(Views::Accounts::MembersList.dom_id)
        expect(response.body).to include("Give full access")
        expect(response.body).to include("now has limited access.")
      end

      it "rejects an unknown access level" do
        update_access(member_membership, "admin", as: :turbo_stream)

        expect(response).to have_http_status(:unprocessable_content)
        expect(member_membership.reload).to be_access_level_full
      end

      it "does not change the owner's own access" do
        update_access(owner_membership, "limited", as: :turbo_stream)

        expect(response).to have_http_status(:not_found)
        expect(owner_membership.reload).to be_access_level_full
      end
    end

    context "as a non-owner member" do
      before { sign_in member }

      it "is refused" do
        update_access(member_membership, "full", as: :turbo_stream)

        expect(response).to have_http_status(:forbidden)
        expect(member_membership.reload).to be_access_level_full
      end
    end
  end
end
