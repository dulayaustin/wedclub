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
end
