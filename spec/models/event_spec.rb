require 'rails_helper'

RSpec.describe Event, type: :model do
  describe 'associations' do
    it { should belong_to(:account) }
    it { should have_many(:guests).dependent(:destroy) }
    it { should have_many(:guest_categories).dependent(:destroy) }
    it { should have_many(:guest_groups).dependent(:destroy) }
    it { should have_many(:entourage_tags).dependent(:destroy) }
    it { should have_many(:supplier_categories).dependent(:destroy) }
    it { should have_many(:checklists).dependent(:destroy) }
  end

  describe 'validations' do
    it { should validate_presence_of(:title) }
  end

  describe 'attributes' do
    it { should respond_to(:theme_description) }
    it { should respond_to(:theme_colors) }
    it { should respond_to(:hashtag) }
  end

  describe '#theme_colors=' do
    it 'normalizes hex casing, drops blanks and removes duplicate hexes' do
      event = build(:event, theme_colors: [
        '',
        { name: ' Butter Yellow ', hex: '#fae8a4' },
        { 'name' => 'Pale Butter', 'hex' => '#FAE8A4' },
        { name: 'Olive Green', hex: '#708238' }
      ])

      expect(event.theme_colors).to eq([
        { 'name' => 'Butter Yellow', 'hex' => '#FAE8A4' },
        { 'name' => 'Olive Green', 'hex' => '#708238' }
      ])
    end
  end

  describe 'ThemeColor#swatch_hex' do
    it 'returns the hex when it is valid' do
      expect(ThemeColor.new(name: 'Gold', hex: '#D4AF37').swatch_hex).to eq('#D4AF37')
    end

    it 'falls back to a neutral swatch for an invalid hex' do
      expect(ThemeColor.new(name: 'Bad', hex: '#000;color:red').swatch_hex).to eq(ThemeColor::UNKNOWN_SWATCH_HEX)
    end
  end

  describe 'theme color validation' do
    it 'accepts named hex colors' do
      expect(build(:event, theme_colors: [ { name: 'Sage Green', hex: '#9CAF88' } ])).to be_valid
    end

    it 'rejects an invalid hex' do
      event = build(:event, theme_colors: [ { name: 'Mystery', hex: 'red' } ])
      expect(event).not_to be_valid
      expect(event.errors[:theme_colors]).to be_present
    end

    it 'rejects a color without a name' do
      expect(build(:event, theme_colors: [ { name: '', hex: '#9CAF88' } ])).not_to be_valid
    end

    it 'rejects more than the maximum number of colors' do
      colors = Array.new(ThemeColor::MAXIMUM_PER_EVENT + 1) { |index| { name: "Color #{index}", hex: format('#%06X', index) } }
      expect(build(:event, theme_colors: colors)).not_to be_valid
    end
  end

  describe '#currency' do
    it 'delegates to the account currency' do
      account = build(:account, currency: 'USD')
      event   = build(:event, account: account)
      expect(event.currency).to eq('USD')
    end
  end

  describe '#time_zone' do
    it 'delegates to the account time_zone' do
      account = build(:account, time_zone: 'America/Los_Angeles')
      event   = build(:event, account: account)
      expect(event.time_zone).to eq('America/Los_Angeles')
    end
  end

  describe '#in_zone' do
    it 'runs the block with Time.zone set to the account time_zone' do
      account = build(:account, time_zone: 'Asia/Tokyo')
      event   = build(:event, account: account)
      captured = event.in_zone { Time.zone.name }
      expect(captured).to eq('Asia/Tokyo')
    end
  end

  describe 'after_create' do
    let(:event) { create(:event) }
    it 'creates default guest categories' do
      expect(event.guest_categories.pluck(:name)).to match_array(GuestCategory::DEFAULT_CATEGORIES)
    end

    it 'creates default entourage tags' do
      expect(event.entourage_tags.pluck(:name)).to match_array(EntourageTag::DEFAULT_TAGS)
    end

    it 'creates default supplier categories' do
      expect(event.supplier_categories.pluck(:name)).to match_array(SupplierCategory::DEFAULT_CATEGORIES)
    end

    it 'creates default checklists' do
      expect(event.checklists.pluck(:name)).to match_array(Checklist::DEFAULT_CHECKLISTS)
    end
  end

  describe '#notifiable_users' do
    let(:owner)            { create(:user) }
    let(:assigned_staff)   { create(:user) }
    let(:unassigned_staff) { create(:user) }
    let(:limited_staff)    { create(:user) }

    def add_members(account)
      account.account_users.create!(user: owner, role: :coordinator, owner: true)
      account.account_users.create!(user: assigned_staff, role: :coordinator, access_level: :full)
      account.account_users.create!(user: unassigned_staff, role: :coordinator, access_level: :full)
      account.account_users.create!(user: limited_staff, role: :coordinator, access_level: :limited)
    end

    it 'notifies every full-access member of a couple account' do
      account = create(:account).tap { |record| add_members(record) }
      event = create(:event, account: account)

      expect(event.notifiable_users).to contain_exactly(owner, assigned_staff, unassigned_staff)
    end

    it 'notifies the owner and assigned full-access staff of a business account' do
      account = create(:account, :business).tap { |record| add_members(record) }
      event = create(:event, account: account)
      create(:event_member, event: event, user: assigned_staff)
      create(:event_member, event: event, user: limited_staff)

      expect(event.notifiable_users).to contain_exactly(owner, assigned_staff)
    end
  end

  describe "RSVP link" do
    let(:account) { create(:account, time_zone: "Asia/Manila") }
    let(:event_date) { Time.utc(2027, 2, 19, 16) }

    def suggested_slug(**attributes) = build(:event, account: account, event_date: event_date, **attributes).suggested_rsvp_slug

    it "uses the hashtag, then the event name, followed by the date in the event's zone" do
      expect(suggested_slug(title: "Ana & Miguel", hashtag: "#AnaLovesMiguel")).to eq("analovesmiguel-022027")
      expect(suggested_slug(title: "Ana & Miguel", hashtag: "")).to eq("ana-miguel-022027")
      expect(suggested_slug(title: "Ana & Miguel", event_date: nil)).to eq("ana-miguel")
      expect(suggested_slug(title: "愛")).to eq("wedding-022027")
    end

    it "numbers a link that is already taken" do
      create(:event, rsvp_slug: "ana-miguel-022027")
      expect(suggested_slug(title: "Ana & Miguel")).to eq("ana-miguel-022027-2")
    end

    it "keeps the link when the event details change later" do
      event = create(:event, account: account, title: "Ana & Miguel", event_date: event_date, rsvp_enabled: true)
      event.update!(title: "Renamed", event_date: 1.year.from_now)
      expect(event.rsvp_slug).to eq("ana-miguel-022027")
    end
  end
end
