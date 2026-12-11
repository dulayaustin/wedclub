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

  def ordering(sort_column = Guest.arel_table[:position].asc.nulls_last)
    [
      GuestGroup.arel_table[:created_at].asc.nulls_first,
      GuestGroup.arel_table[:id].asc.nulls_first,
      sort_column,
      Guest.arel_table[:id].desc
    ]
  end

  def call(after: nil, sort_column: Guest.arel_table[:position].asc.nulls_last)
    described_class.new(
      guests:        event.guests.left_joins(:guest_group),
      ordering:      ordering(sort_column),
      guest_groups:  event.guest_groups.order(:created_at, :id),
      cursor:        after&.cursor,
      last_group_id: after&.last_group_id
    ).call
  end

  def all_pages(**options)
    pages = [ call(**options) ]
    pages << call(after: pages.last, **options) while pages.last.next_page?
    pages
  end

  context "with ungrouped guests filling the first page" do
    let!(:ungrouped) { create_guests(3) }
    let!(:family_guests) { create_guests(1, guest_group: family) }

    it "returns the first page of ungrouped guests without any group section" do
      result = call

      expect(result.guests).to eq(ungrouped.first(2))
      expect(result.continued_groups).to eq([ nil ])
      expect(result.new_groups).to be_empty
      expect(result.cursor).to be_present
      expect(result.last_group_id).to be_nil
    end

    it "continues the ungrouped list and opens the group the next page reaches" do
      result = call(after: call)

      expect(result.guests).to eq([ ungrouped.last, family_guests.first ])
      expect(result.continued_groups).to eq([ nil ])
      expect(result.new_groups).to eq([ family, friends, empty_group ])
      expect(result.next_page?).to be(false)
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
      result = call(after: call)

      expect(result.guests).to eq([ family_guests.last, friends_guests.first ])
      expect(result.continued_groups).to eq([ family ])
      expect(result.guests_in(family.id)).to eq([ family_guests.last ])
      expect(result.new_groups).to eq([ friends ])
      expect(result.last_group_id).to eq(friends.id)
    end

    it "opens every remaining group, empty ones included, on the last page" do
      result = all_pages.last

      expect(result.guests).to eq([ friends_guests.last ])
      expect(result.continued_groups).to eq([ friends ])
      expect(result.new_groups).to eq([ empty_group ])
      expect(result.next_page?).to be(false)
    end

    it "lists every guest exactly once across the pages" do
      expect(all_pages.flat_map(&:guests)).to eq(family_guests + friends_guests)
    end
  end

  describe "continuing after the last guest shown" do
    let!(:ungrouped) { create_guests(5) }

    it "does not skip a guest when one on an earlier page is deleted" do
      first_page = call
      first_page.guests.first.destroy

      expect(call(after: first_page).guests).to eq(ungrouped[2, 2])
    end

    it "does not repeat a guest when one is added ahead of it" do
      first_page = call
      create(:guest, event: event)

      expect(call(after: first_page).guests).to eq(ungrouped[2, 2])
    end

    it "pages through a sort with blank values, descending" do
      ungrouped.first(2).each { |guest| guest.update!(age_group: nil) }
      sort_column = Guest.arel_table[:age_group].desc.nulls_last
      expected = event.guests.order(sort_column, id: :desc).to_a

      expect(all_pages(sort_column: sort_column).flat_map(&:guests)).to eq(expected)
    end
  end

  it "renders every group when there are no guests" do
    result = call

    expect(result.guests).to be_empty
    expect(result.new_groups).to eq([ family, friends, empty_group ])
    expect(result.next_page?).to be(false)
  end

  it "starts from the top when the cursor cannot be read" do
    guests = create_guests(1)

    result = described_class.new(
      guests: event.guests.left_joins(:guest_group), ordering: ordering, guest_groups: [], cursor: "not-a-cursor"
    ).call

    expect(result.guests).to eq(guests)
  end
end
