# frozen_string_literal: true

# Password input with a show/hide eye toggle, driven by the
# password-visibility controller.
class Views::Shared::PasswordField < Views::Base
  TOGGLE_CLASSES = "absolute inset-y-0 right-0 flex items-center rounded-md px-3 " \
                   "text-muted-foreground hover:text-foreground " \
                   "focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"

  def initialize(id:, name:, label:, error: nil, required: true, **input_attrs)
    @id          = id
    @name        = name
    @label       = label
    @error       = error
    @required    = required
    @input_attrs = input_attrs
  end

  def view_template
    FormField do
      FormFieldLabel(for: @id, required: @required) { @label }

      div(class: "relative", data: { controller: "password-visibility" }) do
        Input(
          id: @id,
          type: :password,
          name: @name,
          required: @required,
          class: "pr-10",
          data: { password_visibility_target: "input" },
          **@input_attrs
        )

        button(
          type: "button",
          tabindex: "-1",
          class: TOGGLE_CLASSES,
          aria_label: "Show password",
          aria_pressed: "false",
          aria_controls: @id,
          data: {
            password_visibility_target: "toggle",
            action: "click->password-visibility#toggle"
          }
        ) do
          span(data: { password_visibility_target: "showIcon" }) do
            heroicon "eye", variant: :outline, options: { class: "size-4" }
          end
          span(class: "hidden", data: { password_visibility_target: "hideIcon" }) do
            heroicon "eye-slash", variant: :outline, options: { class: "size-4" }
          end
        end
      end

      FormFieldError { @error }
    end
  end
end
