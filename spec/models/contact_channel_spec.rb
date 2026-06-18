require "rails_helper"

RSpec.describe ContactChannel, type: :model do
  describe "associations" do
    it { should belong_to(:contact_person) }
  end

  describe "validations" do
    it { should validate_presence_of(:channel_type) }
    it { should validate_presence_of(:value) }
  end

  describe "channel_type enum" do
    it "exposes prefixed predicate methods" do
      channel = build(:contact_channel, :instagram)
      expect(channel).to be_channel_type_instagram
    end

    it "defines the expected channel types" do
      expect(ContactChannel.channel_types.keys).to include(
        "phone", "mobile", "email", "whatsapp", "viber", "instagram", "facebook", "website"
      )
    end
  end
end
