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

  describe 'email confirmation' do
    it 'is unconfirmed when created through the normal flow' do
      user = create(:user, :unconfirmed)
      expect(user).not_to be_confirmed
    end

    it 'cannot authenticate until confirmed' do
      user = create(:user, :unconfirmed, password: 'password123')
      expect(user.active_for_authentication?).to be(false)
      user.confirm
      expect(user.active_for_authentication?).to be(true)
    end

    it 'enqueues confirmation instructions on create' do
      expect {
        create(:user, :unconfirmed)
      }.to have_enqueued_mail(Devise::Mailer, :confirmation_instructions)
    end
  end
end
