require "rails_helper"

RSpec.describe "Guest entourage tags", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:account) { create(:account) }
  let!(:event) { create(:event, account: account) }
  let(:guest) { create(:guest, event: event) }
  let(:best_man) { event.entourage_tags.find_by!(name: "Best Man") }
  let(:ninong) { event.entourage_tags.find_by!(name: "Ninong") }

  before do
    account.account_users.create!(user: user, owner: true)
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  def frame_headers(placement) = { "Turbo-Frame" => Views::Guests::EntourageTagsForm.frame_id(guest, placement) }

  describe "GET /guests/:guest_id/entourage_tags/edit" do
    it "renders the chips combobox with every event tag, selecting the guest's tags" do
      guest.update!(entourage_tags: [ best_man ])

      get edit_guest_entourage_tags_path(guest, placement: "desktop"), headers: frame_headers("desktop")

      document = Nokogiri::HTML(response.body)
      options = document.css("input[name='guest[entourage_tag_ids][]'][type=checkbox]")
      expect(options.map { |option| option["value"].to_i }).to eq(event.entourage_tags.order(:id).ids)
      expect(options.select { |option| option["checked"] }.map { |option| option["value"].to_i }).to eq([ best_man.id ])
      expect(document.css("[data-slot='combobox-chips']")).to be_present
      expect(document.css("form[data-controller~='inline-tags']")).to be_present
    end

    it "falls back to the desktop frame for an unknown placement" do
      get edit_guest_entourage_tags_path(guest, placement: "sidebar"), headers: frame_headers("desktop")

      expect(response.body).to include(%(<turbo-frame id="#{Views::Guests::EntourageTagsForm.frame_id(guest, 'desktop')}">))
    end
  end

  describe "GET /guests/:guest_id/entourage_tags" do
    it "renders the tag badges and the edit link back into the frame" do
      guest.update!(entourage_tags: [ best_man ])

      get guest_entourage_tags_path(guest, placement: "mobile"), headers: frame_headers("mobile")

      document = Nokogiri::HTML(response.body)
      frame = document.at_css("turbo-frame##{Views::Guests::EntourageTagsForm.frame_id(guest, 'mobile')}")
      expect(frame.text).to include("Best Man")
      expect(frame.at_css("a[aria-label='Manage tags']")["href"]).to eq(edit_guest_entourage_tags_path(guest, placement: "mobile"))
    end
  end

  describe "PATCH /guests/:guest_id/entourage_tags" do
    it "replaces the guest's tags and swaps both frames back to badges with a toast" do
      guest.update!(entourage_tags: [ ninong ])

      patch guest_entourage_tags_path(guest), params: { guest: { entourage_tag_ids: [ "", best_man.id ] } }, as: :turbo_stream

      expect(guest.reload.entourage_tags).to contain_exactly(best_man)
      Views::Guests::EntourageTagsForm::PLACEMENTS.each do |placement|
        expect(response.body).to include(%(target="#{Views::Guests::EntourageTagsForm.frame_id(guest, placement)}"))
      end
      expect(response.body).to include("Guest tags updated.")
    end

    it "keeps each frame's layout class when swapping back to badges" do
      patch guest_entourage_tags_path(guest), params: { guest: { entourage_tag_ids: [ "", best_man.id ] } }, as: :turbo_stream

      document = Nokogiri::HTML(response.body)
      frames = document.css("template turbo-frame").to_h { |frame| [ frame["id"], frame["class"] ] }
      expect(frames).to eq(
        Views::Guests::EntourageTagsForm.frame_id(guest, "desktop") => "block",
        Views::Guests::EntourageTagsForm.frame_id(guest, "mobile")  => "contents"
      )
    end

    it "re-renders the editor from the saved tags with an error toast when the guest cannot be saved" do
      guest.update!(entourage_tags: [ ninong ])
      guest.update_column(:last_name, "")

      patch guest_entourage_tags_path(guest, placement: "mobile"), params: { guest: { entourage_tag_ids: [ "", best_man.id ] } }, as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
      expect(guest.reload.entourage_tags).to contain_exactly(ninong)
      frame_selector = "turbo-frame#" + Views::Guests::EntourageTagsForm.frame_id(guest, "mobile")
      form = Nokogiri::HTML(response.body).at_css("#{frame_selector} form[data-controller~='inline-tags']")
      expect(form).to be_present
      expect(form.css("input[type=checkbox][checked]").map { |option| option["value"].to_i }).to eq([ ninong.id ])
      expect(response.body).to include("Could not update guest tags.")
    end

    it "clears every tag when only the blank value is sent" do
      guest.update!(entourage_tags: [ best_man ])

      patch guest_entourage_tags_path(guest), params: { guest: { entourage_tag_ids: [ "" ] } }, as: :turbo_stream

      expect(guest.reload.entourage_tags).to be_empty
    end

    it "drops tags from another event" do
      foreign_tag = create(:entourage_tag)

      patch guest_entourage_tags_path(guest), params: { guest: { entourage_tag_ids: [ "", foreign_tag.id ] } }, as: :turbo_stream

      expect(guest.reload.entourage_tags).to be_empty
    end

    it "does not touch another event's guest" do
      foreign_guest = create(:guest)

      patch guest_entourage_tags_path(foreign_guest), params: { guest: { entourage_tag_ids: [ "", best_man.id ] } }, as: :turbo_stream

      expect(response).to have_http_status(:not_found)
      expect(foreign_guest.reload.entourage_tags).to be_empty
    end
  end
end
