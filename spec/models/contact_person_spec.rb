require "rails_helper"

RSpec.describe ContactPerson, type: :model do
  describe "associations" do
    it { should belong_to(:contactable) }
    it { should have_many(:contact_channels).dependent(:destroy) }
  end

  describe "validations" do
    it { should validate_presence_of(:name) }
  end

  describe "nested attributes for channels" do
    it "accepts nested attributes and rejects all-blank channels" do
      person = create(:contact_person, contact_channels_attributes: [
        { channel_type: "mobile", value: "+63 917 555 1234" },
        { channel_type: "", value: "" }
      ])
      expect(person.contact_channels.size).to eq(1)
      expect(person.contact_channels.first).to be_channel_type_mobile
    end

    it "destroys associated channels when destroyed" do
      person = create(:contact_person, :with_channels)
      expect { person.destroy }.to change(ContactChannel, :count).by(-2)
    end
  end

  describe "primary uniqueness" do
    let(:supplier) { create(:event_supplier) }

    it "unsets the previous primary when a new primary is set on the same contactable" do
      first  = create(:contact_person, :primary, contactable: supplier)
      second = create(:contact_person, :primary, contactable: supplier)

      expect(second.reload).to be_is_primary
      expect(first.reload).not_to be_is_primary
    end

    it "does not affect primaries on a different contactable" do
      other_supplier = create(:event_supplier)
      other_primary  = create(:contact_person, :primary, contactable: other_supplier)
      create(:contact_person, :primary, contactable: supplier)

      expect(other_primary.reload).to be_is_primary
    end
  end
end
