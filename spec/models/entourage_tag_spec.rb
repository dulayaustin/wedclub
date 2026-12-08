require 'rails_helper'

RSpec.describe EntourageTag, type: :model do
  describe 'associations' do
    it { should belong_to(:event) }
    it { should have_many(:guest_entourage_tags).dependent(:destroy) }
    it { should have_many(:guests).through(:guest_entourage_tags) }
  end

  describe 'validations' do
    subject { build(:entourage_tag) }

    it { should validate_presence_of(:name) }
    it { should validate_uniqueness_of(:name).scoped_to(:event_id) }
  end

  describe '.color_options_for' do
    it 'lists black and white first, then the event palette without repeating them' do
      event = create(:event, theme_colors: [ { name: "Navy Blue", hex: "#1F2A44" }, { name: "Classic White", hex: "#FFFFFF" } ])

      expect(EntourageTag.color_options_for(event).map(&:hex)).to eq([ "#000000", "#FFFFFF", "#1F2A44" ])
    end

    it "keeps the palette's own name for a standard color" do
      event = create(:event, theme_colors: [ { name: "Classic White", hex: "#FFFFFF" } ])

      expect(EntourageTag.color_options_for(event).map(&:name)).to eq([ "Black", "Classic White" ])
    end
  end

  describe 'color' do
    let(:event) { create(:event, theme_colors: [ { name: "Navy Blue", hex: "#1F2A44" } ]) }
    let(:entourage_tag) { create(:entourage_tag, event: event) }

    it 'accepts a color from the event palette, normalized to uppercase' do
      entourage_tag.update!(color: " #1f2a44 ")

      expect(entourage_tag.color).to eq("#1F2A44")
      expect(entourage_tag.theme_color.hex).to eq("#1F2A44")
    end

    it 'treats a blank color as the default' do
      entourage_tag.update!(color: "")

      expect(entourage_tag.color).to be_nil
      expect(entourage_tag.theme_color).to be_nil
    end

    it 'rejects a color outside the event palette' do
      entourage_tag.color = "#800020"

      expect(entourage_tag).not_to be_valid
      expect(entourage_tag.errors[:color]).to include("must be black, white or one of the event's theme colors")
    end

    it 'accepts black and white without them being in the event palette' do
      event.update!(theme_colors: [])

      expect(entourage_tag.update(color: "#000000")).to be(true)
      expect(entourage_tag.update(color: "#ffffff")).to be(true)
      expect(entourage_tag.color).to eq("#FFFFFF")
    end

    it 'reports a missing event instead of raising when a color is set' do
      orphan_tag = EntourageTag.new(name: "Orphan", color: "#1F2A44")

      expect(orphan_tag).not_to be_valid
      expect(orphan_tag.errors[:event]).to be_present
    end

    it 'keeps a color that was later removed from the palette' do
      entourage_tag.update!(color: "#1F2A44")
      event.update!(theme_colors: [])

      expect(entourage_tag.reload.update(name: "Renamed")).to be(true)
      expect(entourage_tag.color).to eq("#1F2A44")
    end
  end
end
