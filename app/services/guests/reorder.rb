module Guests
  class Reorder
    Result = Data.define(:success) do
      def success? = success
    end

    def initialize(event:, guest_ids:)
      @event     = event
      @guest_ids = Array(guest_ids).map(&:to_i).uniq
    end

    def call
      return Result.new(success: false) if moved_guests.empty?

      write_positions if changed_positions.any?

      Result.new(success: true)
    end

    private

    def changed_positions
      @changed_positions ||= reordered_guests.each_with_index.filter_map do |guest, index|
        [ guest.id, index ] unless guest.position == index
      end
    end

    def write_positions
      position_by_id = Arel::Nodes::Case.new(Guest.arel_table[:id])
      changed_positions.each { |id, position| position_by_id.when(id).then(position) }

      @event.guests.where(id: changed_positions.map(&:first)).update_all(position: position_by_id)
    end

    def current_order
      @current_order ||= @event.guests.order(:position, id: :desc).to_a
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
