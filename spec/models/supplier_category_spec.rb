require 'rails_helper'

RSpec.describe SupplierCategory, type: :model do
  describe 'enums' do
    it { should define_enum_for(:status).with_values(active: 0, inactive: 1, deleted: 2) }
  end

  describe 'validations' do
    subject { build(:supplier_category) }

    it { should validate_presence_of(:name) }
    it { should validate_uniqueness_of(:name).case_insensitive }
  end
end
