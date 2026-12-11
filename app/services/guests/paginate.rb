module Guests
  class Paginate
    PER_PAGE = 20

    Result = Data.define(:guests, :continued_groups, :new_groups, :next_page, :last_group_id) do
      def next_page? = next_page.present?

      def guests_in(guest_group_id)
        guests.select { |guest| guest.guest_group_id == guest_group_id }
      end
    end

    def initialize(guests:, guest_groups:, page: 1, last_group_id: nil)
      @guests        = guests
      @guest_groups  = guest_groups.to_a
      @page          = [ page.to_i, 1 ].max
      @last_group_id = last_group_id.presence&.to_i
    end

    def call
      Result.new(
        guests:           page_guests,
        continued_groups: continued_groups,
        new_groups:       new_groups,
        next_page:        (@page + 1 if next_page?),
        last_group_id:    (@guest_groups[last_group_index].id unless last_group_index.negative?)
      )
    end

    private

    def window
      @window ||= @guests.offset((@page - 1) * PER_PAGE).limit(PER_PAGE + 1).to_a
    end

    def page_guests = window.first(PER_PAGE)

    def next_page? = window.size > PER_PAGE

    def continued_groups
      rendered_ids = page_guests.map(&:guest_group_id).uniq.select { |guest_group_id| group_index(guest_group_id) <= rendered_group_index }
      rendered_ids.map { |guest_group_id| guest_group_id && @guest_groups[group_index(guest_group_id)] }
    end

    def new_groups
      return [] if last_group_index <= rendered_group_index

      @guest_groups[(rendered_group_index + 1)..last_group_index]
    end

    def rendered_group_index
      @rendered_group_index ||= group_index(@last_group_id)
    end

    def last_group_index
      @last_group_index ||= if next_page?
        [ group_index(page_guests.last.guest_group_id), rendered_group_index ].max
      else
        @guest_groups.size - 1
      end
    end

    def group_index(guest_group_id)
      group_indexes.fetch(guest_group_id, -1)
    end

    def group_indexes
      @group_indexes ||= @guest_groups.each_with_index.to_h { |guest_group, index| [ guest_group.id, index ] }
    end
  end
end
