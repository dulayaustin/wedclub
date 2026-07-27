require 'rails_helper'

RSpec.describe ChecklistItems::Reorder do
  let(:event) { create(:event) }
  let(:checklist) { event.checklists.first }
  let(:group) { create(:checklist_group, checklist: checklist) }

  def call(checklist_group_id:, checklist_item_ids:, on: checklist)
    described_class.new(
      checklist:          on,
      checklist_group_id: checklist_group_id,
      checklist_item_ids: checklist_item_ids
    ).call
  end

  describe '#call' do
    context 'reordering within the ungrouped list' do
      let!(:first)  { create(:checklist_item, checklist: checklist, content: "First") }
      let!(:second) { create(:checklist_item, checklist: checklist, content: "Second") }
      let!(:third)  { create(:checklist_item, checklist: checklist, content: "Third") }

      it 'returns a successful result' do
        expect(call(checklist_group_id: "", checklist_item_ids: [ third.id, first.id, second.id ])).to be_success
      end

      it 'renumbers positions to match the given order' do
        call(checklist_group_id: "", checklist_item_ids: [ third.id, first.id, second.id ])

        expect(checklist.checklist_items.order(:position).pluck(:content)).to eq(%w[Third First Second])
      end

      it 'leaves the items ungrouped' do
        call(checklist_group_id: "", checklist_item_ids: [ third.id, first.id, second.id ])

        expect(checklist.checklist_items.pluck(:checklist_group_id).uniq).to eq([ nil ])
      end
    end

    context 'reordering within a group' do
      let!(:first)  { create(:checklist_item, checklist: checklist, checklist_group: group, content: "First") }
      let!(:second) { create(:checklist_item, checklist: checklist, checklist_group: group, content: "Second") }

      it 'renumbers positions within the group' do
        call(checklist_group_id: group.id, checklist_item_ids: [ second.id, first.id ])

        expect(group.checklist_items.reload.pluck(:content)).to eq(%w[Second First])
      end
    end

    context 'moving an item into a different group' do
      let(:other_group) { create(:checklist_group, checklist: checklist) }
      let!(:resident) { create(:checklist_item, checklist: checklist, checklist_group: other_group, content: "Resident") }
      let!(:moved) { create(:checklist_item, checklist: checklist, checklist_group: group, content: "Moved") }

      it 'reparents the item and places it at the dropped index' do
        call(checklist_group_id: other_group.id, checklist_item_ids: [ moved.id, resident.id ])

        expect(moved.reload.checklist_group_id).to eq(other_group.id)
        expect(other_group.checklist_items.reload.pluck(:content)).to eq(%w[Moved Resident])
      end

      it 'empties the source group' do
        call(checklist_group_id: other_group.id, checklist_item_ids: [ moved.id, resident.id ])

        expect(group.checklist_items.reload).to be_empty
      end
    end

    context 'moving an item out of a group into the ungrouped list' do
      let!(:moved) { create(:checklist_item, checklist: checklist, checklist_group: group) }

      it 'clears the group' do
        call(checklist_group_id: "", checklist_item_ids: [ moved.id ])

        expect(moved.reload.checklist_group_id).to be_nil
      end
    end

    context 'with an item id from another checklist' do
      let(:other_item) { create(:checklist_item) }
      let!(:own_item) { create(:checklist_item, checklist: checklist) }

      it 'ignores the foreign id' do
        expect {
          call(checklist_group_id: "", checklist_item_ids: [ other_item.id, own_item.id ])
        }.not_to change { other_item.reload.attributes }
      end

      it 'still orders the items it does own' do
        call(checklist_group_id: "", checklist_item_ids: [ other_item.id, own_item.id ])

        expect(own_item.reload.position).to eq(1)
      end
    end

    context 'with a group id from another checklist' do
      let(:other_group) { create(:checklist_group) }
      let!(:item) { create(:checklist_item, checklist: checklist) }

      it 'returns a failed result' do
        expect(call(checklist_group_id: other_group.id, checklist_item_ids: [ item.id ])).not_to be_success
      end

      it 'does not reparent the item' do
        call(checklist_group_id: other_group.id, checklist_item_ids: [ item.id ])

        expect(item.reload.checklist_group_id).to be_nil
      end
    end
  end
end
