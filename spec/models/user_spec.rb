require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'associations' do
    it { should have_many(:account_users).dependent(:destroy) }
    it { should have_many(:accounts).through(:account_users) }
    it { should have_one(:address).dependent(:destroy) }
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

  describe '#initials' do
    it 'upcases the first letter of each name' do
      user = build(:user, first_name: 'ada', last_name: 'lovelace')
      expect(user.initials).to eq('AL')
    end
  end

  describe 'address' do
    it 'accepts nested attributes' do
      user = create(:user)
      user.update!(address_attributes: { line1: '1 Main St', city: 'Makati', state: 'Metro Manila', country: 'Philippines' })

      expect(user.reload.address.city).to eq('Makati')
    end

    it 'rejects an all-blank address' do
      user = create(:user)
      user.update!(address_attributes: { line1: '', line2: '', city: '', state: '', country: '' })

      expect(user.reload.address).to be_nil
    end
  end

  describe 'avatar' do
    let(:user) { create(:user) }

    def attach(content_type: 'image/png', bytes: 'fake-bytes')
      user.avatar.attach(io: StringIO.new(bytes), filename: 'avatar.png', content_type: content_type)
    end

    it 'accepts an image' do
      attach
      expect(user).to be_valid
    end

    it 'rejects a non-image content type' do
      attach(content_type: 'application/pdf')

      expect(user).not_to be_valid
      expect(user.errors[:avatar]).to include('must be an image')
    end

    it 'rejects a file over the size limit' do
      attach(bytes: 'a' * (User::MAX_AVATAR_BYTE_SIZE + 1))

      expect(user).not_to be_valid
      expect(user.errors[:avatar].first).to match(/smaller than 5MB/)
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

  describe 'sort preferences' do
    let(:user) { create(:user) }

    it 'defaults to an empty hash' do
      expect(user.sort_preferences).to eq({})
      expect(user.sort_preference('event_suppliers')).to be_nil
    end

    it 'stores a preference per resource' do
      user.remember_sort_preference('event_suppliers', column: 'name', direction: 'asc')
      user.remember_sort_preference('guests', column: 'last_name', direction: 'desc')

      expect(user.reload.sort_preference('event_suppliers'))
        .to eq({ 'column' => 'name', 'direction' => 'asc' })
      expect(user.sort_preference('guests'))
        .to eq({ 'column' => 'last_name', 'direction' => 'desc' })
    end

    it 'overwrites the preference for the same resource' do
      user.remember_sort_preference('event_suppliers', column: 'name', direction: 'asc')
      user.remember_sort_preference('event_suppliers', column: 'cost', direction: 'desc')

      expect(user.reload.sort_preferences.keys).to eq([ 'event_suppliers' ])
      expect(user.sort_preference('event_suppliers'))
        .to eq({ 'column' => 'cost', 'direction' => 'desc' })
    end

    it 'skips the write when the preference is unchanged' do
      user.remember_sort_preference('event_suppliers', column: 'name', direction: 'asc')

      expect(user).not_to receive(:update_column)
      user.remember_sort_preference('event_suppliers', column: 'name', direction: 'asc')
    end

    it 'forgets only the named resource' do
      user.remember_sort_preference('event_suppliers', column: 'name', direction: 'asc')
      user.remember_sort_preference('guests', column: 'last_name', direction: 'desc')

      user.forget_sort_preference('event_suppliers')

      expect(user.reload.sort_preferences.keys).to eq([ 'guests' ])
    end

    it 'is a no-op when forgetting a resource with no preference' do
      expect { user.forget_sort_preference('event_suppliers') }
        .not_to change { user.reload.sort_preferences }
    end
  end
end
