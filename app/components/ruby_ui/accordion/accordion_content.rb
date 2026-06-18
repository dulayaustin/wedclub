# frozen_string_literal: true

module RubyUI
  class AccordionContent < Base
    def view_template(&)
      div(**attrs) do
        # Clipping wrapper: hides the content while the grid row collapses.
        div(data: { ruby_ui__accordion_target: "inner" }, style: "overflow: hidden;", &)
      end
    end

    private

    def default_attrs
      {
        data: {
          ruby_ui__accordion_target: "content"
        },
        # `grid-template-rows: 0fr -> 1fr` animates to the content's natural
        # height without measuring it (set/managed by the controller).
        style: "display: grid; grid-template-rows: 0fr; transition: grid-template-rows 200ms ease-in-out;"
      }
    end
  end
end
