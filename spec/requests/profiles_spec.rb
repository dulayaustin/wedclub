require 'rails_helper'

RSpec.describe "Profiles", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user, first_name: "Ada", last_name: "Lovelace") }

  before { sign_in user }

  def upload(content_type: "image/png", bytes: "fake-bytes")
    Rack::Test::UploadedFile.new(StringIO.new(bytes), content_type, original_filename: "avatar.png")
  end

  describe "PATCH /profile" do
    it "updates the name and phone and redirects home" do
      patch profile_path, params: { user: { first_name: "Grace", last_name: "Hopper", phone: "+639171234567" } }

      expect(response).to redirect_to(root_path)
      expect(user.reload.first_name).to eq("Grace")
      expect(user.last_name).to eq("Hopper")
      expect(user.phone).to eq("+639171234567")
    end

    it "replaces the panel and the sidebar chip over turbo stream" do
      patch profile_path,
            params: { user: { first_name: "Grace", last_name: "Hopper" } },
            as: :turbo_stream

      expect(response).to have_http_status(:success)
      expect(response.body).to include('target="profile-details"')
      expect(response.body).to include('target="sidebar-user-chip"')
      expect(response.body).to include("Grace Hopper")
    end

    it "creates the nested address" do
      patch profile_path, params: {
        user: {
          first_name: "Ada", last_name: "Lovelace",
          address_attributes: { line1: "1 Main St", city: "Makati", state: "Metro Manila", country: "Philippines" }
        }
      }

      expect(user.reload.address.line1).to eq("1 Main St")
      expect(user.address.city_state_country).to eq("Makati, Metro Manila, Philippines")
    end

    it "updates the existing address in place" do
      user.create_address!(line1: "Old", city: "Cebu City", state: "Cebu", country: "Philippines")

      patch profile_path, params: {
        user: {
          first_name: "Ada", last_name: "Lovelace",
          address_attributes: { id: user.address.id, line1: "New", city: "Cebu City", state: "Cebu", country: "Philippines" }
        }
      }

      expect(user.reload.address.line1).to eq("New")
      expect(Address.where(addressable: user).count).to eq(1)
    end

    it "attaches the avatar" do
      patch profile_path, params: { user: { first_name: "Ada", last_name: "Lovelace", avatar: upload } }

      expect(user.reload.avatar).to be_attached
    end

    it "purges the avatar when remove_avatar is checked" do
      user.avatar.attach(io: StringIO.new("fake-bytes"), filename: "avatar.png", content_type: "image/png")

      perform_enqueued_jobs do
        patch profile_path, params: { remove_avatar: "1", user: { first_name: "Ada", last_name: "Lovelace" } }
      end

      expect(user.reload.avatar).not_to be_attached
    end

    it "keeps the newly uploaded avatar when remove_avatar is also checked" do
      user.avatar.attach(io: StringIO.new("old-bytes"), filename: "old.png", content_type: "image/png")

      patch profile_path, params: { remove_avatar: "1", user: { first_name: "Ada", last_name: "Lovelace", avatar: upload } }

      expect(user.reload.avatar).to be_attached
      expect(user.avatar.filename.to_s).to eq("avatar.png")
    end

    it "re-renders the form with 422 when the name is blank" do
      patch profile_path,
            params: { user: { first_name: "", last_name: "Lovelace" } },
            as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('target="profile-settings-form"')
      expect(user.reload.first_name).to eq("Ada")
    end

    it "re-renders the form with 422 when the avatar is not an image" do
      patch profile_path,
            params: { user: { first_name: "Ada", last_name: "Lovelace", avatar: upload(content_type: "application/pdf") } },
            as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("must be an image")
      expect(user.reload.avatar).not_to be_attached
    end

    it "only ever updates the signed-in user" do
      other = create(:user, first_name: "Other")

      patch profile_path, params: { user: { first_name: "Hijacked", last_name: "Lovelace" } }

      expect(other.reload.first_name).to eq("Other")
      expect(user.reload.first_name).to eq("Hijacked")
    end
  end

  describe "authentication" do
    before { sign_out user }

    it "redirects unauthenticated requests to sign in" do
      patch profile_path, params: { user: { first_name: "Grace" } }
      expect(response).to redirect_to(new_user_session_path)
    end
  end
end
