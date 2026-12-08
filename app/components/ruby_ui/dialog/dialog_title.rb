# frozen_string_literal: true

module RubyUI
  class DialogTitle < Base
    def view_template(&)
      h2(**attrs, &)
    end

    private

    def default_attrs
      {
        class: "font-heading text-lg leading-none font-semibold tracking-tight",
        data_ruby_ui__dialog_target: "title"
      }
    end
  end
end
