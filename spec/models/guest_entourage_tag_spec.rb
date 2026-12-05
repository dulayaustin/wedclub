require 'rails_helper'

RSpec.describe GuestEntourageTag, type: :model do
  describe 'associations' do
    it { should belong_to(:guest) }
    it { should belong_to(:entourage_tag) }
  end

  describe 'validations' do
    subject { create(:guest_entourage_tag) }

    it { should validate_uniqueness_of(:entourage_tag_id).scoped_to(:guest_id) }
  end
end
