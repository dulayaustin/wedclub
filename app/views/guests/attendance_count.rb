# frozen_string_literal: true

class Views::Guests::AttendanceCount < Views::Base
  COLORS = {
    "attended" => "text-success",
    "pending" => "text-warning"
  }.freeze

  MUTED = "text-muted-foreground"

  def initialize(filter:, count:)
    @filter = filter
    @count = count
  end

  def view_template
    sup(
      id: "guest-count-#{@filter}",
      class: [ "self-start ml-0.5 text-[0.625rem] font-semibold leading-none tabular-nums", color_class ]
    ) { @count.to_s }
  end

  private

  def color_class = @count.zero? ? MUTED : COLORS.fetch(@filter, MUTED)
end
