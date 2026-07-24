# frozen_string_literal: true

class Views::Checklists::ProgressBar < Views::Base
  def initialize(percent:, css: nil)
    @percent = percent.to_f.clamp(0, 100)
    @css = css
  end

  def view_template
    div(
      role: "progressbar",
      aria_valuenow: @percent.round,
      aria_valuemin: 0,
      aria_valuemax: 100,
      aria_valuetext: "#{@percent.round}%",
      class: [ "relative h-2 overflow-hidden rounded-full bg-muted", @css ]
    ) do
      div(class: [ "h-full rounded-full transition-all duration-300", fill_color ], style: "width: #{@percent}%")
    end
  end

  private

  def fill_color
    if @percent >= 100
      "bg-emerald-500"
    elsif @percent >= 50
      "bg-sky-500"
    else
      "bg-amber-500"
    end
  end
end
