module Guests
  class Paginate
    PER_PAGE = 20

    Result = Data.define(:guests, :continued_groups, :new_groups, :cursor, :last_group_id) do
      def next_page? = cursor.present?

      def guests_in(guest_group_id)
        guests.select { |guest| guest.guest_group_id == guest_group_id }
      end
    end

    Term = Data.define(:expression, :descending, :nulls_first) do
      def self.from(ordering)
        nulls = ordering.class if ordering.is_a?(Arel::Nodes::NullsFirst) || ordering.is_a?(Arel::Nodes::NullsLast)
        direction = nulls ? ordering.expr : ordering

        new(
          expression:  direction.expr,
          descending:  direction.descending?,
          nulls_first: nulls ? nulls == Arel::Nodes::NullsFirst : direction.descending?
        )
      end
    end

    def initialize(guests:, ordering:, guest_groups:, cursor: nil, last_group_id: nil)
      @guests        = guests
      @terms         = ordering.map { |order| Term.from(order) }
      @ordering      = ordering
      @guest_groups  = guest_groups.to_a
      @cursor_values = decode_cursor(cursor)
      @last_group_id = last_group_id.presence&.to_i
    end

    def call
      Result.new(
        guests:           page_guests,
        continued_groups: continued_groups,
        new_groups:       new_groups,
        cursor:           (encode_cursor(page_guests.last) if next_page?),
        last_group_id:    (@guest_groups[last_group_index].id unless last_group_index.negative?)
      )
    end

    private

    def window
      @window ||= after_cursor(@guests)
        .select(Guest.arel_table[Arel.star], *cursor_columns)
        .order(*@ordering)
        .limit(PER_PAGE + 1)
        .to_a
    end

    def page_guests = window.first(PER_PAGE)

    def next_page? = window.size > PER_PAGE

    def cursor_columns
      @terms.each_with_index.map { |term, index| Arel::Nodes::As.new(term.expression, Arel.sql(cursor_column(index))) }
    end

    def cursor_column(index) = "page_cursor_#{index}"

    def after_cursor(scope)
      return scope unless @cursor_values

      conditions = @terms.each_with_index.filter_map do |term, index|
        beyond = beyond_cursor(term, @cursor_values[index])
        next unless beyond

        @terms.first(index).each_with_index.reduce(beyond) do |condition, (earlier_term, earlier_index)|
          condition.and(Arel::Nodes::IsNotDistinctFrom.new(earlier_term.expression, Arel::Nodes.build_quoted(@cursor_values[earlier_index])))
        end
      end

      conditions.empty? ? scope.none : scope.where(conditions.reduce { |combined, condition| combined.or(condition) })
    end

    def beyond_cursor(term, value)
      if value.nil?
        return Arel::Nodes::NotEqual.new(term.expression, nil) if term.nulls_first

        return
      end

      quoted = Arel::Nodes.build_quoted(value)
      beyond = term.descending ? Arel::Nodes::LessThan.new(term.expression, quoted) : Arel::Nodes::GreaterThan.new(term.expression, quoted)
      term.nulls_first ? beyond : beyond.or(Arel::Nodes::Equality.new(term.expression, nil))
    end

    def encode_cursor(guest)
      values = @terms.each_index.map { |index| cursor_value(guest[cursor_column(index)]) }
      Base64.urlsafe_encode64(values.to_json, padding: false)
    end

    def cursor_value(value)
      value.respond_to?(:utc) ? value.utc.strftime("%Y-%m-%d %H:%M:%S.%6N") : value
    end

    def decode_cursor(cursor)
      return if cursor.blank?

      values = JSON.parse(Base64.urlsafe_decode64(cursor))
      values if values.is_a?(Array) && values.size == @terms.size && values.all? { |value| value.nil? || value.is_a?(String) || value.is_a?(Integer) }
    rescue ArgumentError, JSON::ParserError
      nil
    end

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
