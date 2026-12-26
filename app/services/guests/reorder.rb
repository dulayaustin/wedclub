module Guests
  class Reorder
    Result = Data.define(:success, :released_leader, :affected_group_ids) do
      def success? = success
    end

    def initialize(event:, guest_ids:, moved_guest_id: nil, guest_group_id: nil)
      @event          = event
      @guest_ids      = Array(guest_ids).map(&:to_i).uniq
      @moved_guest_id = moved_guest_id.presence&.to_i
      @guest_group_id = guest_group_id
    end

    def call
      return Result.new(success: false, released_leader: nil, affected_group_ids: []) if moved_guests.empty? || target_group_id == :invalid

      released_leader = nil
      Guest.transaction do
        if regrouped_guest
          move_into_target_group
          released_leader = regrouped_guest if release_leadership.positive?
        end
        write_positions if changed_positions.any?
      end

      Result.new(success: true, released_leader: released_leader, affected_group_ids: affected_group_ids)
    end

    private

    def regrouped_guest
      @regrouped_guest ||= moved_guests.find { |guest| guest.id == @moved_guest_id }
    end

    def affected_group_ids
      return [] unless regrouped_guest

      [ regrouped_guest.guest_group_id, target_group_id ].compact.uniq
    end

    def target_group_id
      return @target_group_id if defined?(@target_group_id)

      @target_group_id = if @moved_guest_id.nil? || @guest_group_id.blank?
        nil
      else
        @event.guest_groups.where(id: @guest_group_id).pick(:id) || :invalid
      end
    end

    def move_into_target_group
      @event.invited_guests.where(id: regrouped_guest.id).update_all(guest_group_id: target_group_id)
    end

    def release_leadership
      @event.guest_groups.where(leader_id: regrouped_guest.id).where.not(id: target_group_id).update_all(leader_id: nil)
    end

    def changed_positions
      @changed_positions ||= reordered_guests.each_with_index.filter_map do |guest, index|
        [ guest.id, index ] unless guest.position == index
      end
    end

    def write_positions
      position_by_id = Arel::Nodes::Case.new(Guest.arel_table[:id])
      changed_positions.each { |id, position| position_by_id.when(id).then(position) }

      @event.invited_guests.where(id: changed_positions.map(&:first)).update_all(position: position_by_id)
    end

    def current_order
      @current_order ||= @event.invited_guests.order(:position, id: :desc).to_a
    end

    def moved_guests
      @moved_guests ||= begin
        guests_by_id = current_order.index_by(&:id)
        @guest_ids.filter_map { |id| guests_by_id[id] }
      end
    end

    def reordered_guests
      moved_ids = moved_guests.map(&:id).to_set
      queue     = moved_guests.dup

      current_order.map { |guest| moved_ids.include?(guest.id) ? queue.shift : guest }
    end
  end
end
