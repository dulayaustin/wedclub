require "rails_helper"

RSpec.describe "Entourage tags", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account) }
  let!(:event) { create(:event, account: account) }
  let(:best_man) { event.entourage_tags.find_by!(name: "Best Man") }

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  describe "POST /entourage_tags" do
    it "adds a tag to the current event" do
      post entourage_tags_path, params: { entourage_tag: { name: "Veil Sponsor" } }, as: :turbo_stream

      expect(event.entourage_tags.pluck(:name)).to include("Veil Sponsor")
      expect(response.body).to include("Entourage tag added.")
    end

    it "refuses a duplicate name" do
      post entourage_tags_path, params: { entourage_tag: { name: "Best Man" } }, as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
      expect(event.entourage_tags.where(name: "Best Man").count).to eq(1)
    end
  end

  describe "PATCH /entourage_tags/:id" do
    it "renames the tag" do
      patch entourage_tag_path(best_man), params: { entourage_tag: { name: "Best Person" } }, as: :turbo_stream

      expect(best_man.reload.name).to eq("Best Person")
    end

    it "does not touch another event's tag" do
      foreign_tag = create(:entourage_tag, name: "Foreign Sponsor")

      patch entourage_tag_path(foreign_tag), params: { entourage_tag: { name: "Hijacked" } }, as: :turbo_stream

      expect(response).to have_http_status(:not_found)
      expect(foreign_tag.reload.name).to eq("Foreign Sponsor")
    end
  end

  describe "DELETE /entourage_tags/:id" do
    it "removes the tag from its guests" do
      guest = create(:guest, event: event, entourage_tags: [ best_man ])

      delete entourage_tag_path(best_man), as: :turbo_stream

      expect(EntourageTag.exists?(best_man.id)).to be(false)
      expect(guest.reload.entourage_tags).to be_empty
      expect(response.body).to include("Entourage tag deleted.")
    end
  end
end
