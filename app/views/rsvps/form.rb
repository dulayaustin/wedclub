# frozen_string_literal: true

class Views::Rsvps::Form < Views::Base
  ANSWER_LABELS = {
    "attending" => "Yes, joyfully accept",
    "declined"  => "No, regretfully decline"
  }.freeze

  PLUS_ONE_LABELS = {
    "attending" => "Yes, I'm bringing a plus-one",
    "declined"  => "No, it's just me"
  }.freeze

  def self.dom_id = "rsvp-reply-form"

  def initialize(event:, reply:)
    @event = event
    @reply = reply
    @guest = reply.guest
  end

  def view_template
    Form(
      id: self.class.dom_id,
      action: rsvp_guest_path(@event.rsvp_slug, @guest.rsvp_token),
      method: :post,
      class: "group/reply space-y-6"
    ) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")

      render_heading
      answer_field(:rsvp_status, "Will you attend our wedding?", ANSWER_LABELS, required: true)
      render_plus_one_fields if @guest.allow_plus_one?
      render_contact_fields

      Button(type: :submit, variant: :primary, class: "w-full") { "Send RSVP" }
    end
  end

  private

  def render_heading
    div(class: "space-y-1") do
      Heading(level: 2, class: "text-xl font-semibold break-words") { "Hi, #{@guest.full_name}!" }
      if @guest.replied?
        Text(class: "text-sm text-muted-foreground") { "We already have your reply. Sending this again will replace it." }
      end
      a(href: rsvp_path(@event.rsvp_slug), class: "text-sm text-muted-foreground underline underline-offset-4 hover:text-foreground") do
        "Not you? Search again"
      end
    end
  end

  def render_contact_fields
    div(class: "hidden space-y-4 group-has-[#rsvp-status-attending:checked]/reply:block") do
      FormField do
        FormFieldLabel(for: "rsvp_reply_email") { "Email Address (optional)" }
        Input(id: "rsvp_reply_email", type: :text, inputmode: "email", autocapitalize: "none", name: "rsvp_reply[email]", value: @reply.email.to_s, autocomplete: "email")
        FormFieldError { @reply.errors[:email].first }
      end
      render Views::Shared::PhoneField.new(record: @reply, parent_param: "rsvp_reply", label: "Phone (optional)")
      if @guest.replied?
        Text(class: "text-sm text-muted-foreground") { "Leave these blank to keep the details you already sent." }
      end
    end
  end

  def render_plus_one_fields
    div(class: "hidden space-y-4 group-has-[#rsvp-status-attending:checked]/reply:block") do
      answer_field(:plus_one_rsvp_status, "Will you bring a plus-one?", PLUS_ONE_LABELS)
      div(class: "hidden gap-4 sm:grid-cols-2 group-has-[#plus-one-rsvp-status-attending:checked]/reply:grid") do
        plus_one_name_field(:plus_one_first_name, "Plus-One First Name")
        plus_one_name_field(:plus_one_last_name, "Plus-One Last Name")
      end
    end
  end

  def plus_one_name_field(attribute, label)
    FormField do
      FormFieldLabel(for: "rsvp_reply_#{attribute}", required: true) { label }
      Input(
        id: "rsvp_reply_#{attribute}",
        type: :text,
        name: "rsvp_reply[#{attribute}]",
        value: @reply.public_send(attribute).to_s,
        autocomplete: "off"
      )
      FormFieldError { @reply.errors[attribute].first }
    end
  end

  def answer_field(attribute, question, labels, required: false)
    question_id = "rsvp-reply-#{attribute.to_s.dasherize}-question"

    FormField(role: "radiogroup", aria: { labelledby: question_id }) do
      p(id: question_id, class: "text-sm font-medium") { question }
      labels.each do |value, label|
        label(
          class: "flex cursor-pointer items-center gap-3 rounded-md border border-border p-4 text-sm " \
                 "has-checked:border-primary has-checked:bg-primary/5"
        ) do
          RadioButton(
            id: "#{attribute.to_s.dasherize}-#{value}",
            name: "rsvp_reply[#{attribute}]",
            value: value,
            checked: @reply.public_send(attribute) == value,
            required: required
          )
          span { label }
        end
      end
      FormFieldError { @reply.errors[attribute].first }
    end
  end
end
