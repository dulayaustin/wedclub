require 'rails_helper'

RSpec.describe Guests::Reorder do
  let(:event) { create(:event) }

  let!(:first)  { create(:guest, event: event, first_name: "First") }
  let!(:second) { create(:guest, event: event, first_name: "Second") }
  let!(:third)  { create(:guest, event: event, first_name: "Third") }
  let!(:fourth) { create(:guest, event: event, first_name: "Fourth") }

  def call(guest_ids)
    described_class.new(event: event, guest_ids: guest_ids).call
  end

  def manual_order = event.guests.order(:position, id: :desc).pluck(:first_name)

  describe '#call' do
    it 'starts from newest first' do
      expect(manual_order).to eq(%w[Fourth Third Second First])
    end

    it 'renumbers every guest to match the given order' do
      expect(call([ first.id, second.id, third.id, fourth.id ])).to be_success

      expect(manual_order).to eq(%w[First Second Third Fourth])
      expect(event.guests.order(:position).pluck(:position)).to eq([ 0, 1, 2, 3 ])
    end

    it 'reorders a filtered subset within the slots it already holds' do
      call([ first.id, third.id ])

      expect(manual_order).to eq(%w[Fourth First Second Third])
    end

    it 'repairs tied positions' do
      event.guests.update_all(position: 0)

      call([ second.id, first.id ])

      expect(event.guests.distinct.count(:position)).to eq(4)
      expect(manual_order.values_at(2, 3)).to eq(%w[Second First])
    end

    it 'saves the order even when a guest would fail validation' do
      first.update_column(:last_name, "")

      expect(call([ first.id, second.id, third.id, fourth.id ])).to be_success
      expect(manual_order).to eq(%w[First Second Third Fourth])
    end

    it 'fails when none of the ids belong to the event' do
      expect(call([ create(:guest).id ])).not_to be_success
      expect(call([])).not_to be_success
    end

    describe 'moving between groups' do
      let(:guest_group) { create(:guest_group, event: event) }

      def call_in_group(guest_ids, guest_group_id, moved_guest_id:)
        described_class.new(event: event, guest_ids: guest_ids, moved_guest_id: moved_guest_id, guest_group_id: guest_group_id).call
      end

      it 'puts only the dragged guest into the destination group' do
        second.update!(guest_group: create(:guest_group, event: event))

        expect(call_in_group([ first.id, second.id ], guest_group.id, moved_guest_id: first.id)).to be_success

        expect(first.reload.guest_group).to eq(guest_group)
        expect(second.reload.guest_group).not_to eq(guest_group)
      end

      it 'orders the guests within the destination group' do
        second.update!(guest_group: guest_group)

        call_in_group([ first.id, second.id ], guest_group.id, moved_guest_id: first.id)

        expect(event.guests.where(guest_group: guest_group).order(:position).pluck(:first_name)).to eq(%w[First Second])
      end

      it 'takes the dragged guest out of its group when dropped in the ungrouped list' do
        first.update!(guest_group: guest_group)

        expect(call_in_group([ first.id, second.id ], "", moved_guest_id: first.id)).to be_success

        expect(first.reload.guest_group).to be_nil
      end

      it 'changes no group when nobody was dragged between lists' do
        first.update!(guest_group: guest_group)

        expect(call_in_group([ second.id, first.id ], "", moved_guest_id: nil)).to be_success

        expect(first.reload.guest_group).to eq(guest_group)
      end

      it 'rejects a group from another event and changes nothing' do
        outsider_group = create(:guest_group)

        expect(call_in_group([ first.id ], outsider_group.id, moved_guest_id: first.id)).not_to be_success

        expect(first.reload.guest_group).to be_nil
        expect(manual_order).to eq(%w[Fourth Third Second First])
      end
    end

    it 'releases the leadership of a leader moved out of their group' do
      guest_group = create(:guest_group, event: event)
      first.update!(guest_group: guest_group)
      guest_group.update!(leader: first)

      result = described_class.new(event: event, guest_ids: [ first.id ], moved_guest_id: first.id, guest_group_id: "").call

      expect(result.released_leader).to eq(first)
      expect(guest_group.reload.leader).to be_nil
    end

    it 'keeps the leadership when a leader is reordered within their group' do
      guest_group = create(:guest_group, event: event)
      first.update!(guest_group: guest_group)
      guest_group.update!(leader: first)

      result = described_class.new(event: event, guest_ids: [ first.id ], moved_guest_id: first.id, guest_group_id: guest_group.id).call

      expect(result.released_leader).to be_nil
      expect(guest_group.reload.leader).to eq(first)
    end
  end
end
