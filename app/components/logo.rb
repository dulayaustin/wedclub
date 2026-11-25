# frozen_string_literal: true

class Components::Logo < Components::Base
  MARK_SVG = Rails.root.join("public/wedclub-logo.svg").read.freeze

  def initialize(class_name: nil)
    @class_name = class_name
  end

  def view_template
    span(class: [ "inline-flex shrink-0 [&>svg]:size-full", @class_name ], aria_hidden: "true") do
      raw safe(MARK_SVG)
    end
  end
end
