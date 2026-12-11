# frozen_string_literal: true

module TableSortable
  extend ActiveSupport::Concern

  DIRECTIONS       = %w[asc desc].freeze
  RESET_SORT       = "none"
  PREFETCH_HEADERS = %w[X-Sec-Purpose Sec-Purpose X-Purpose X-Moz].freeze
  PREFETCH_MARKERS = %w[prefetch prerender preview].freeze

  Definition = Data.define(:default_column, :default_direction, :descending_first, :columns) do
    def attributes = columns.call.transform_keys(&:to_s)
  end

  Sort = Data.define(:column, :direction, :default, :attributes, :descending_first) do
    def default?   = default
    def ascending? = direction == "asc"

    def active?(candidate) = column == candidate.to_s

    def next_query_params_for(candidate)
      first_direction = first_direction_for(candidate)
      return { sort: candidate.to_s, direction: first_direction } unless active?(candidate)
      return { sort: TableSortable::RESET_SORT } unless direction == first_direction

      { sort: candidate.to_s, direction: first_direction == "asc" ? "desc" : "asc" }
    end

    def first_direction_for(candidate) = descending_first.include?(candidate.to_s) ? "desc" : "asc"

    def to_query_params = default? ? {} : to_explicit_query_params

    def to_explicit_query_params = { sort: column, direction: direction }

    def clause
      attribute = attributes.fetch(column)
      ordering  = ascending? ? attribute.asc : attribute.desc

      ordering.nulls_last
    end
  end

  included do
    class_attribute :sort_definition, instance_writer: false
  end

  class_methods do
    def sortable_table(default:, direction: "desc", descending_first: [], &columns)
      self.sort_definition = Definition.new(
        default_column:    default.to_s,
        default_direction: direction,
        descending_first:  descending_first.map(&:to_s),
        columns:           columns
      )
    end
  end

  private

  def current_sort
    @current_sort ||= resolve_sort(sort_definition)
  end

  def resolve_sort(definition)
    attributes = definition.attributes
    remember_as = controller_name

    return reset_sort(definition, attributes) if params[:sort] == RESET_SORT

    requested = requested_sort(attributes.keys, definition.default_direction)
    remember_sort(remember_as, *requested) if requested

    column, direction = requested ||
                        remembered_sort(remember_as, attributes.keys, definition.default_direction) ||
                        [ definition.default_column, definition.default_direction ]

    build_sort(definition, attributes, column, direction)
  end

  def build_sort(definition, attributes, column, direction)
    Sort.new(
      column:     column,
      direction:  direction,
      default:          column == definition.default_column && direction == definition.default_direction,
      attributes:       attributes,
      descending_first: definition.descending_first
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

  def reset_sort(definition, attributes)
    forget_sort_preference(controller_name)

    build_sort(definition, attributes, definition.default_column, definition.default_direction)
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
    sort_preferences_available?(remember_as) && !prefetch_request? && !turbo_frame_request?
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
