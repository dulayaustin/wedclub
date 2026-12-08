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

  describe "PATCH /entourage_tags/:id/color" do
    before { event.update!(theme_colors: [ { name: "Navy Blue", hex: "#1F2A44" } ]) }

    it "saves a palette color, refreshes the row and preview, and toasts" do
      patch entourage_tag_color_path(best_man), params: { entourage_tag: { color: "#1F2A44" } }, as: :turbo_stream

      expect(best_man.reload.color).to eq("#1F2A44")
      expect(response.body).to include(Views::EntourageTags::Row.dom_id(best_man), Views::EntourageTags::ColorPreview.dom_id(best_man))
      expect(response.body).to include("background-color: #1F2A44", "color: #{ThemeColor::LIGHT_TEXT_HEX}")
      expect(response.body).to include("Tag color updated.")
    end

    it "saves black even though it is not in the event palette" do
      patch entourage_tag_color_path(best_man), params: { entourage_tag: { color: "#000000" } }, as: :turbo_stream

      expect(best_man.reload.color).to eq("#000000")
      expect(response.body).to include("background-color: #000000", "color: #{ThemeColor::LIGHT_TEXT_HEX}")
    end

    it "clears the color back to the default" do
      best_man.update!(color: "#1F2A44")

      patch entourage_tag_color_path(best_man), params: { entourage_tag: { color: "" } }, as: :turbo_stream

      expect(best_man.reload.color).to be_nil
    end

    it "refuses a color outside the event palette" do
      patch entourage_tag_color_path(best_man), params: { entourage_tag: { color: "#800020" } }, as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
      expect(best_man.reload.color).to be_nil
      expect(response.body).to include("must be black, white or one of the event&#39;s theme colors")
      expect(response.body).not_to include("background-color: #800020")
    end

    it "does not touch another event's tag" do
      foreign_tag = create(:entourage_tag)

      patch entourage_tag_color_path(foreign_tag), params: { entourage_tag: { color: "#1F2A44" } }, as: :turbo_stream

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /entourage_tags/:id/color/edit" do
    it "offers the default, black, white and the event palette as auto-submitting choices" do
      event.update!(theme_colors: [ { name: "Navy Blue", hex: "#1F2A44" } ])

      get edit_entourage_tag_color_path(best_man), headers: { "Turbo-Frame" => Views::EntourageTags::ColorForm.frame_id(best_man) }

      document = Nokogiri::HTML(response.body)
      radios = document.css("input[name='entourage_tag[color]']")
      expect(radios.map { |radio| radio["value"] }).to eq([ "", "#000000", "#FFFFFF", "#1F2A44" ])
      expect(radios.map { |radio| radio["data-action"] }.uniq).to eq([ "change->auto-submit#submit" ])
      expect(document.css("button[type=submit], input[type=submit]")).to be_empty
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
