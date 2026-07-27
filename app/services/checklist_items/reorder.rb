module ChecklistItems
  # Only the destination list is renumbered. The source list keeps its old
  # positions with a gap, which is harmless: reads order by position ascending
  # after partitioning by group, so values colliding across groups never matter.
  class Reorder
    Result = Data.define(:success, :checklist) do
      def success? = success
    end

    def initialize(checklist:, checklist_group_id:, checklist_item_ids:)
      @checklist          = checklist
      @checklist_group_id = checklist_group_id
      @checklist_item_ids = Array(checklist_item_ids)
    end

    def call
      group_id = resolve_group_id
      return failure if group_id == :invalid

      ChecklistItem.transaction do
        @checklist_item_ids.each_with_index do |id, index|
          item = items[id.to_i]
          next unless item

          item.update!(checklist_group_id: group_id, position: index)
        end
      end

      Result.new(success: true, checklist: @checklist)
    end

    private

    def failure = Result.new(success: false, checklist: @checklist)

    # Scoped to the checklist so a group id from another checklist is rejected.
    def resolve_group_id
      return nil if @checklist_group_id.blank?

      @checklist.checklist_groups.where(id: @checklist_group_id).pick(:id) || :invalid
    end

    def items
      @items ||= @checklist.checklist_items.where(id: @checklist_item_ids).index_by(&:id)
    end
  end
end
