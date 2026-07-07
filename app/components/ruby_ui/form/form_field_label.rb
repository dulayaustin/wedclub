# frozen_string_literal: true

module RubyUI
  class FormFieldLabel < Base
    def initialize(required: false, **attrs)
      @required = required
      super(**attrs)
    end

    def view_template(&block)
      label(**attrs) do
        yield if block
        if @required
          whitespace
          span(class: "text-destructive", aria: { hidden: "true" }) { "*" }
        end
      end
    end

    private

    def default_attrs
      {
        class: [
          "empty:hidden text-sm font-medium leading-none",
          "peer-disabled:cursor-not-allowed peer-disabled:opacity-70",
          "peer-aria-disabled:cursor-not-allowed peer-aria-disabled:opacity-70 peer-aria-disabled:pointer-events-none"
        ]
      }
    end
  end
end
