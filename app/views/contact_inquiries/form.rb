# frozen_string_literal: true

class Views::ContactInquiries::Form < Views::Base
  def self.dom_id = "contact-inquiry-form"

  def initialize(contact_inquiry:)
    @contact_inquiry = contact_inquiry
  end

  def view_template
    Form(id: self.class.dom_id, action: contact_path, method: :post, enctype: "multipart/form-data", class: "space-y-4") do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")

      inquirer_type_field

      div(class: "grid grid-cols-1 gap-4 sm:grid-cols-2") do
        text_field(:name, label: "Your Name", autocomplete: "name", required: true)
        text_field(:email, label: "Email", type: :email, autocomplete: "email", required: true)
      end

      div(class: "grid grid-cols-1 gap-4 sm:grid-cols-2") do
        text_field(:phone, label: "Phone", type: :tel, autocomplete: "tel")
        text_field(:company_name, label: "Business Name", autocomplete: "organization", hint: "For suppliers, venues and coordinators.")
      end

      FormField do
        FormFieldLabel(for: "contact_inquiry_message", required: true) { "Message" }
        Textarea(
          id: "contact_inquiry_message",
          name: "contact_inquiry[message]",
          rows: "6",
          maxlength: ContactInquiry::MAXIMUM_MESSAGE_LENGTH,
          placeholder: "How can we help?",
          required: true
        ) { @contact_inquiry.message.to_s }
        FormFieldError { @contact_inquiry.errors[:message].first }
      end

      attachments_field
      honeypot_field

      Button(type: :submit, variant: :primary, class: "w-full") { "Send Message" }
    end
  end

  private

  def inquirer_type_field
    FormField do
      FormFieldLabel(required: true) { "I am a" }
      Select do
        SelectInput(name: "contact_inquiry[inquirer_type]", value: selected_inquirer_type, id: "contact_inquiry_inquirer_type")
        SelectTrigger do
          if selected_inquirer_type
            SelectValue(placeholder: "Select one", id: "contact_inquiry_inquirer_type") do
              ContactInquiry::INQUIRER_TYPE_LABELS.fetch(selected_inquirer_type)
            end
          else
            SelectValue(placeholder: "Select one", id: "contact_inquiry_inquirer_type")
          end
        end
        SelectContent(outlet_id: "contact_inquiry_inquirer_type") do
          SelectGroup do
            ContactInquiry::INQUIRER_TYPE_LABELS.each do |inquirer_type, label|
              SelectItem(value: inquirer_type) { label }
            end
          end
        end
      end
      FormFieldError { @contact_inquiry.errors[:inquirer_type].first }
    end
  end

  def text_field(attribute, label:, type: :text, autocomplete: nil, required: false, hint: nil)
    FormField do
      FormFieldLabel(for: "contact_inquiry_#{attribute}", required: required) { label }
      Input(
        id: "contact_inquiry_#{attribute}",
        type: type,
        name: "contact_inquiry[#{attribute}]",
        value: @contact_inquiry.public_send(attribute).to_s,
        autocomplete: autocomplete,
        required: required
      )
      FormFieldHint { hint } if hint
      FormFieldError { @contact_inquiry.errors[attribute].first }
    end
  end

  def attachments_field
    FormField do
      FormFieldLabel(for: "contact_inquiry_attachments") { "Screenshots or Photos" }
      Input(
        id: "contact_inquiry_attachments",
        type: :file,
        name: "contact_inquiry[attachments][]",
        multiple: true,
        accept: ContactInquiry::ALLOWED_ATTACHMENT_CONTENT_TYPES.join(",")
      )
      FormFieldHint { "Optional. Up to #{ContactInquiry::MAXIMUM_ATTACHMENTS} images, #{ContactInquiry::MAXIMUM_ATTACHMENT_BYTE_SIZE / 1.megabyte}MB each." }
      FormFieldError { @contact_inquiry.errors[:attachments].first }
    end
  end

  def honeypot_field
    div(class: "hidden", aria_hidden: "true") do
      label(for: "contact_inquiry_referral_code") { "Referral code" }
      input(
        id: "contact_inquiry_referral_code",
        type: :text,
        name: "contact_inquiry[referral_code]",
        tabindex: "-1",
        autocomplete: "off",
        data: { "1p-ignore": true, lpignore: "true", bwignore: true, form_type: "other" }
      )
    end
  end

  def selected_inquirer_type
    @contact_inquiry.inquirer_type if ContactInquiry::INQUIRER_TYPE_LABELS.key?(@contact_inquiry.inquirer_type)
  end
end
