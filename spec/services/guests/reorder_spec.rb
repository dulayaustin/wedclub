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

      def call_in_group(guest_ids, guest_group_id)
        described_class.new(event: event, guest_ids: guest_ids, guest_group_id: guest_group_id).call
      end

      it 'puts the listed guests into the destination group' do
        expect(call_in_group([ first.id, second.id ], guest_group.id)).to be_success

        expect(event.guests.where(guest_group: guest_group)).to contain_exactly(first, second)
        expect(third.reload.guest_group).to be_nil
      end

      it 'orders the guests within the destination group' do
        call_in_group([ second.id, first.id ], guest_group.id)

        expect(event.guests.where(guest_group: guest_group).order(:position).pluck(:first_name)).to eq(%w[Second First])
      end

      it 'takes the listed guests out of their group when no group is given' do
        first.update!(guest_group: guest_group)

        expect(call_in_group([ first.id, second.id ], "")).to be_success

        expect(first.reload.guest_group).to be_nil
      end

      it 'rejects a group from another event and changes nothing' do
        outsider_group = create(:guest_group)

        expect(call_in_group([ first.id ], outsider_group.id)).not_to be_success

        expect(first.reload.guest_group).to be_nil
        expect(manual_order).to eq(%w[Fourth Third Second First])
      end
    end
  end
end
