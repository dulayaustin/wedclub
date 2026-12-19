# frozen_string_literal: true

class Views::Rsvps::Form < Views::Base
  ANSWER_LABELS = {
    "attending" => "Attending",
    "declined"  => "Not Attending"
  }.freeze

  ANSWER_SUMMARIES = {
    "You're attending."     => "hidden font-medium group-has-[#rsvp-status-attending:checked]/reply:inline",
    "You're not attending." => "hidden font-medium group-has-[#rsvp-status-declined:checked]/reply:inline"
  }.freeze

  ATTENDANCE_DATE_FORMAT = "%B %-d, %Y"

  ANSWERED = "group-has-[#rsvp-status-attending:checked]/reply:block group-has-[#rsvp-status-declined:checked]/reply:block"
  UNANSWERED = "group-has-[#rsvp-status-attending:checked]/reply:hidden group-has-[#rsvp-status-declined:checked]/reply:hidden"
  ANSWER_BUTTON_CLASSES = "flex h-11 cursor-pointer items-center justify-center rounded-md border border-input bg-background px-4 " \
                          "text-sm font-medium shadow-xs hover:bg-accent hover:text-accent-foreground " \
                          "has-checked:border-primary has-checked:bg-primary has-checked:text-primary-foreground " \
                          "has-focus-visible:outline-2 has-focus-visible:outline-offset-2 has-focus-visible:outline-ring"

  PLUS_ONE_LABELS = {
    "attending" => "Yes, I'll bring a companion",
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
      action: rsvp_guest_path(@event.rsvp_page.slug, @guest.rsvp_token),
      method: :post,
      class: "group/reply space-y-6"
    ) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")

      render_heading
      render_attendance_step
      div(class: "hidden space-y-6 supports-[not_selector(:has(*))]:block #{ANSWERED}") do
        render_answer_summary
        render_contact_fields if @reply.collects_contact_details?
        render_plus_one_fields if @guest.allow_plus_one?

        Button(type: :submit, variant: :primary, class: "w-full") { "Send RSVP" }
      end
    end
  end

  private

  def render_heading
    div(class: "space-y-1") do
      Heading(level: 2, class: "text-xl font-semibold break-words") { "Hi, #{@guest.full_name}!" }
      Text(class: "text-sm font-medium") { "We reserve #{@guest.reserved_seats_label} for you" }
      a(href: rsvp_path(@event.rsvp_page.slug), class: "text-sm text-muted-foreground underline underline-offset-4 hover:text-foreground") do
        "Not you? Search again"
      end
    end
  end

  def render_attendance_step
    question_id = "rsvp-reply-rsvp-status-question"
    invitation_id = "rsvp-reply-rsvp-status-invitation"

    FormField(role: "radiogroup", aria: { labelledby: question_id, describedby: invitation_id }, class: UNANSWERED) do
      div(class: "space-y-1") do
        p(id: question_id, class: "text-base font-medium") { attendance_question }
        p(id: invitation_id, class: "text-sm text-muted-foreground") do
          "Please let us know if you'll be celebrating with us on our special day."
        end
      end
      div(class: "grid grid-cols-2 gap-3") do
        ANSWER_LABELS.each do |value, answer_label|
          label(class: ANSWER_BUTTON_CLASSES) do
            input(
              type: :radio,
              id: "rsvp-status-#{value}",
              name: "rsvp_reply[rsvp_status]",
              value: value,
              checked: @reply.rsvp_status == value,
              required: true,
              class: "sr-only"
            )
            span { answer_label }
          end
        end
      end
      FormFieldError { @reply.errors[:rsvp_status].first }
    end
  end

  def attendance_question
    return "Will you celebrate with us?" unless @event.event_date

    "See you on #{format_event_date(@event.event_date, zone: @event.time_zone, format: ATTENDANCE_DATE_FORMAT)}?"
  end

  def render_answer_summary
    div(
      class: "flex items-center justify-between gap-3 rounded-md bg-muted px-4 py-3 text-sm supports-[not_selector(:has(*))]:hidden",
      data: { controller: "rsvp-answer" }
    ) do
      ANSWER_SUMMARIES.each { |summary, summary_classes| span(class: summary_classes) { summary } }
      button(
        type: :button,
        class: "cursor-pointer text-muted-foreground underline underline-offset-4 hover:text-foreground",
        data: { action: "rsvp-answer#change" }
      ) { "Change answer" }
    end
  end

  def render_contact_fields
    div(class: "hidden supports-[not_selector(:has(*))]:block group-has-[#rsvp-status-attending:checked]/reply:block") do
      FormField do
        FormFieldLabel(for: "rsvp_reply_email") { "Email Address" }
        Input(id: "rsvp_reply_email", type: :text, inputmode: "email", autocapitalize: "none", name: "rsvp_reply[email]", value: @reply.email.to_s, autocomplete: "email")
        FormFieldError { @reply.errors[:email].first }
      end
    end
  end

  def render_plus_one_fields
    div(class: "hidden space-y-4 supports-[not_selector(:has(*))]:block group-has-[#rsvp-status-attending:checked]/reply:block") do
      answer_field(
        :plus_one_answer,
        "Will you be bringing someone?",
        PLUS_ONE_LABELS,
        description: "Your invitation includes a plus-one, so you're welcome to bring a companion."
      )
      div(class: "hidden gap-4 sm:grid-cols-2 supports-[not_selector(:has(*))]:grid group-has-[#plus-one-answer-attending:checked]/reply:grid") do
        plus_one_name_field(:plus_one_first_name, "Companion's First Name")
        plus_one_name_field(:plus_one_last_name, "Companion's Last Name")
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

  def answer_field(attribute, question, labels, description:)
    question_id = "rsvp-reply-#{attribute.to_s.dasherize}-question"
    description_id = "rsvp-reply-#{attribute.to_s.dasherize}-description"

    FormField(role: "radiogroup", aria: { labelledby: question_id, describedby: description_id }) do
      div(class: "space-y-1") do
        p(id: question_id, class: "text-sm font-medium") { question }
        p(id: description_id, class: "text-sm text-muted-foreground") { description }
      end
      labels.each do |value, label|
        label(
          class: "flex cursor-pointer items-center gap-3 rounded-md border border-border p-4 text-sm " \
                 "has-checked:border-primary has-checked:bg-primary/5"
        ) do
          RadioButton(
            id: "#{attribute.to_s.dasherize}-#{value}",
            name: "rsvp_reply[#{attribute}]",
            value: value,
            checked: @reply.public_send(attribute) == value
          )
          span { label }
        end
      end
      FormFieldError { @reply.errors[attribute].first }
    end
  end
end
