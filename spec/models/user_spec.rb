require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'associations' do
    it { should have_many(:account_users).dependent(:destroy) }
    it { should have_many(:accounts).through(:account_users) }
  end

  describe 'validations' do
    it { should validate_presence_of(:first_name) }
    it { should validate_presence_of(:last_name) }
  end

  describe '#full_name' do
    it 'joins the first and last name' do
      user = build(:user, first_name: 'Ada', last_name: 'Lovelace')
      expect(user.full_name).to eq('Ada Lovelace')
    end
  end
end
