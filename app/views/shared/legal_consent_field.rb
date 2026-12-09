# frozen_string_literal: true

class Views::Shared::LegalConsentField < Views::Base
  def initialize(user:)
    @user = user
  end

  def view_template
    FormField do
      div(class: "flex items-start gap-2") do
        input(type: :hidden, name: "user[terms_accepted]", value: "0", autocomplete: "off")
        Checkbox(id: "user_terms_accepted", name: "user[terms_accepted]", value: "1", checked: @user.terms_accepted, required: true, class: "mt-0.5")
        FormFieldLabel(for: "user_terms_accepted", class: "block text-sm font-normal leading-snug") do
          plain "I agree to the "
          a(href: terms_path, target: "_blank", class: "underline underline-offset-4 hover:text-primary") { "Terms of Service" }
          plain " and consent to the processing of my personal data as described in the "
          a(href: privacy_path, target: "_blank", class: "underline underline-offset-4 hover:text-primary") { "Privacy Policy" }
          plain "."
        end
      end
      FormFieldError { @user.errors[:terms_accepted].first }
    end
  end
end
