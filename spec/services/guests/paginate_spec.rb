require 'rails_helper'

RSpec.describe Guests::Paginate do
  let(:event) { create(:event) }
  let!(:family) { create(:guest_group, event: event, name: "Family", created_at: 3.days.ago) }
  let!(:friends) { create(:guest_group, event: event, name: "Friends", created_at: 2.days.ago) }
  let!(:empty_group) { create(:guest_group, event: event, name: "Empty", created_at: 1.day.ago) }

  before { stub_const("Guests::Paginate::PER_PAGE", 2) }

  def create_guests(count, guest_group: nil)
    Array.new(count) { create(:guest, event: event, guest_group: guest_group) }.reverse
  end

  def ordered_guests
    event.guests
      .left_joins(:guest_group)
      .order(GuestGroup.arel_table[:created_at].asc.nulls_first, Guest.arel_table[:position].asc, id: :desc)
  end

  def call(page: 1, last_group_id: nil)
    described_class.new(
      guests:        ordered_guests,
      guest_groups:  event.guest_groups.order(:created_at, :id),
      page:          page,
      last_group_id: last_group_id
    ).call
  end

  context "with ungrouped guests filling the first page" do
    let!(:ungrouped) { create_guests(3) }
    let!(:family_guests) { create_guests(1, guest_group: family) }

    it "returns the first page of ungrouped guests without any group section" do
      result = call

      expect(result.guests).to eq(ungrouped.first(2))
      expect(result.continued_groups).to eq([ nil ])
      expect(result.new_groups).to be_empty
      expect(result.next_page).to eq(2)
      expect(result.last_group_id).to be_nil
    end

    it "continues the ungrouped list and opens the group the next page reaches" do
      result = call(page: 2)

      expect(result.guests).to eq([ ungrouped.last, family_guests.first ])
      expect(result.continued_groups).to eq([ nil ])
      expect(result.new_groups).to eq([ family, friends, empty_group ])
      expect(result.next_page).to be_nil
    end
  end

  context "with a group spanning pages" do
    let!(:family_guests) { create_guests(3, guest_group: family) }
    let!(:friends_guests) { create_guests(2, guest_group: friends) }

    it "opens only the groups up to the last guest of the page" do
      result = call

      expect(result.guests).to eq(family_guests.first(2))
      expect(result.continued_groups).to be_empty
      expect(result.new_groups).to eq([ family ])
      expect(result.last_group_id).to eq(family.id)
    end

    it "appends to the group already rendered and opens the next one" do
      result = call(page: 2, last_group_id: family.id)

      expect(result.guests).to eq([ family_guests.last, friends_guests.first ])
      expect(result.continued_groups).to eq([ family ])
      expect(result.guests_in(family.id)).to eq([ family_guests.last ])
      expect(result.new_groups).to eq([ friends ])
      expect(result.last_group_id).to eq(friends.id)
    end

    it "opens every remaining group, empty ones included, on the last page" do
      result = call(page: 3, last_group_id: friends.id)

      expect(result.guests).to eq([ friends_guests.last ])
      expect(result.continued_groups).to eq([ friends ])
      expect(result.new_groups).to eq([ empty_group ])
      expect(result.next_page).to be_nil
    end
  end

  it "renders every group when there are no guests" do
    result = call

    expect(result.guests).to be_empty
    expect(result.new_groups).to eq([ family, friends, empty_group ])
    expect(result.next_page).to be_nil
  end

  it "treats an unknown group id as the ungrouped list" do
    create_guests(1)

    expect(call(last_group_id: "0").continued_groups).to eq([ nil ])
  end
end
