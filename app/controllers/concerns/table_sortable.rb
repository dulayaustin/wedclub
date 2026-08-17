# frozen_string_literal: true

module TableSortable
  extend ActiveSupport::Concern

  DIRECTIONS       = %w[asc desc].freeze
  RESET_SORT       = "none"
  PREFETCH_HEADERS = %w[X-Sec-Purpose Sec-Purpose X-Purpose X-Moz].freeze
  PREFETCH_MARKERS = %w[prefetch prerender preview].freeze

  Sort = Data.define(:column, :direction, :default) do
    def default?   = default
    def ascending? = direction == "asc"

    def active?(candidate) = column == candidate.to_s

    def next_query_params_for(candidate)
      return { sort: candidate.to_s, direction: "asc" } unless active?(candidate)

      ascending? ? { sort: candidate.to_s, direction: "desc" } : { sort: TableSortable::RESET_SORT }
    end

    def to_query_params = default? ? {} : { sort: column, direction: direction }
  end

  private

  def resolve_sort(permitted:, default_column:, default_direction: "desc", remember_as: nil)
    return reset_sort(remember_as, default_column, default_direction) if params[:sort] == RESET_SORT

    requested = requested_sort(permitted, default_direction)
    remember_sort(remember_as, *requested) if requested

    column, direction = requested ||
                        remembered_sort(remember_as, permitted, default_direction) ||
                        [ default_column.to_s, default_direction ]

    Sort.new(
      column:    column,
      direction: direction,
      default:   column == default_column.to_s && direction == default_direction
    )
  end

  def requested_sort(permitted, default_direction)
    return unless permitted.include?(params[:sort])

    [ params[:sort], validated_direction(params[:direction], default_direction) ]
  end

  def remembered_sort(remember_as, permitted, default_direction)
    preference = stored_sort_preference(remember_as)
    return if preference.blank?
    return unless permitted.include?(preference["column"])

    [ preference["column"], validated_direction(preference["direction"], default_direction) ]
  end

  def reset_sort(remember_as, default_column, default_direction)
    forget_sort_preference(remember_as)

    Sort.new(column: default_column.to_s, direction: default_direction, default: true)
  end

  def stored_sort_preference(remember_as)
    return unless sort_preferences_available?(remember_as)

    current_user.sort_preference(remember_as)
  end

  def remember_sort(remember_as, column, direction)
    return unless sort_preferences_writable?(remember_as)

    current_user.remember_sort_preference(remember_as, column: column, direction: direction)
  end

  def forget_sort_preference(remember_as)
    return unless sort_preferences_writable?(remember_as)

    current_user.forget_sort_preference(remember_as)
  end

  def sort_preferences_available?(remember_as)
    remember_as.present? && current_user.present?
  end

  def sort_preferences_writable?(remember_as)
    sort_preferences_available?(remember_as) && !prefetch_request?
  end

  def prefetch_request?
    PREFETCH_HEADERS.any? do |header|
      value = request.headers[header].to_s.downcase
      PREFETCH_MARKERS.any? { |marker| value.include?(marker) }
    end
  end

  def validated_direction(value, default_direction)
    DIRECTIONS.include?(value) ? value : default_direction
  end
end
