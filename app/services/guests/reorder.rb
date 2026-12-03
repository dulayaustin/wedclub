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

      Guest.transaction do
        reordered_guests.each_with_index do |guest, index|
          guest.update!(position: index) unless guest.position == index
        end
      end

      Result.new(success: true)
    end

    private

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
