# frozen_string_literal: true

module TableSortable
  extend ActiveSupport::Concern

  DIRECTIONS = %w[asc desc].freeze

  Sort = Data.define(:column, :direction, :default) do
    def default?   = default
    def ascending? = direction == "asc"

    def active?(candidate) = column == candidate.to_s

    def next_direction_for(candidate)
      return "asc" unless active?(candidate)

      ascending? ? "desc" : "asc"
    end

    def to_query_params = default? ? {} : { sort: column, direction: direction }
  end

  private

  def resolve_sort(permitted:, default_column:, default_direction: "desc")
    column = params[:sort] if permitted.include?(params[:sort])

    return default_sort(default_column, default_direction) if column.nil?

    direction = DIRECTIONS.include?(params[:direction]) ? params[:direction] : default_direction

    Sort.new(
      column:    column,
      direction: direction,
      default:   column == default_column.to_s && direction == default_direction
    )
  end

  def default_sort(default_column, default_direction)
    Sort.new(column: default_column.to_s, direction: default_direction, default: true)
  end
end
