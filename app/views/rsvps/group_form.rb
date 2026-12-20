# frozen_string_literal: true

class Views::Rsvps::GroupForm < Views::Base
  ANSWER_LABELS = {
    "attending" => "Attending",
    "declined"  => "Not Attending"
  }.freeze

  ANSWER_BUTTON_CLASSES = "flex h-9 cursor-pointer items-center justify-center rounded-md border border-input bg-background px-3 " \
                          "text-sm font-medium shadow-xs hover:bg-accent hover:text-accent-foreground " \
                          "has-checked:border-primary has-checked:bg-primary has-checked:text-primary-foreground " \
                          "has-focus-visible:outline-2 has-focus-visible:outline-offset-2 has-focus-visible:outline-ring"

  PLUS_ONE_LABELS = {
    "attending" => "Yes, with a companion",
    "declined"  => "No, just them"
  }.freeze

  def self.dom_id = "rsvp-group-reply-form"

  def initialize(event:, reply:)
    @event = event
    @reply = reply
    @leader = reply.leader
  end

  def view_template
    Form(
      id: self.class.dom_id,
      action: rsvp_group_reply_path(@event.rsvp_page.slug, @leader.rsvp_token),
      method: :post,
      class: "space-y-6"
    ) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")

      render_heading
      render_base_error
      div(class: "space-y-3") do
        @reply.member_replies.each_with_index { |member_reply, index| render_member(member_reply, index) }
      end
      render_replied_members if @reply.replied_members.any?
      render_contact_field if @reply.collects_contact_details?

      Button(type: :submit, variant: :primary, class: "w-full") { "Send RSVP" }
    end
  end

  private

  def render_heading
    div(class: "space-y-1") do
      Heading(level: 2, class: "text-xl font-semibold break-words") { "Hi, #{@leader.full_name}!" }
      Text(class: "text-sm font-medium") { "We reserve #{@reply.reserved_seats_label} for #{@reply.guest_group.name}" }
      Text(class: "text-sm text-muted-foreground") do
        "As the group leader, you can reply for everyone at once. Leave anyone unanswered to let them reply on their own."
      end
      a(href: rsvp_path(@event.rsvp_page.slug), class: "text-sm text-muted-foreground underline underline-offset-4 hover:text-foreground") do
        "Not you? Search again"
      end
    end
  end

  def render_base_error
    message = @reply.errors[:base].first
    return unless message

    p(class: "text-sm font-medium text-destructive", role: "alert") { message }
  end

  def render_member(member_reply, index)
    member = member_reply.guest
    field_prefix = "rsvp_group_reply[members][#{index}]"
    question_id = "rsvp-group-member-#{member.id}-question"

    div(class: "group/member space-y-3 rounded-md border border-border p-4") do
      input(type: :hidden, name: "#{field_prefix}[guest_id]", value: member.id, autocomplete: "off")

      FormField(role: "radiogroup", aria: { labelledby: question_id }) do
        div(class: "flex flex-wrap items-baseline justify-between gap-x-3") do
          p(id: question_id, class: "font-medium break-words") { member.full_name }
          Text(size: "2", weight: "muted") { member_caption(member) }
        end
        div(class: "grid grid-cols-2 gap-2") do
          ANSWER_LABELS.each do |value, answer_label|
            label(class: ANSWER_BUTTON_CLASSES) do
              input(
                type: :radio,
                name: "#{field_prefix}[rsvp_status]",
                value: value,
                checked: member_reply.rsvp_status == value,
                class: [ "sr-only", ("rsvp-member-attending" if value == "attending") ]
              )
              span { answer_label }
            end
          end
        end
        FormFieldError { member_reply.errors[:rsvp_status].first }
      end

      render_plus_one_fields(member_reply, field_prefix) if member.allow_plus_one?
    end
  end

  def member_caption(member)
    seats = member.reserved_seats_label
    member == @leader ? "You · #{seats}" : seats
  end

  def render_plus_one_fields(member_reply, field_prefix)
    member = member_reply.guest
    question_id = "rsvp-group-member-#{member.id}-plus-one-question"

    div(class: "hidden space-y-3 supports-[not_selector(:has(*))]:block group-has-[.rsvp-member-attending:checked]/member:block") do
      FormField(role: "radiogroup", aria: { labelledby: question_id }) do
        p(id: question_id, class: "text-sm font-medium") { "Is #{member.first_name} bringing a companion?" }
        div(class: "grid gap-2 sm:grid-cols-2") do
          PLUS_ONE_LABELS.each do |value, answer_label|
            label(class: "flex cursor-pointer items-center gap-3 rounded-md border border-border p-3 text-sm has-checked:border-primary has-checked:bg-primary/5") do
              RadioButton(
                name: "#{field_prefix}[plus_one_answer]",
                value: value,
                checked: member_reply.plus_one_answer == value,
                class: ("rsvp-member-plus-one-attending" if value == "attending")
              )
              span { answer_label }
            end
          end
        end
        FormFieldError { member_reply.errors[:plus_one_answer].first }
      end

      div(class: "hidden gap-3 sm:grid-cols-2 supports-[not_selector(:has(*))]:grid group-has-[.rsvp-member-plus-one-attending:checked]/member:grid") do
        plus_one_name_field(member_reply, field_prefix, :plus_one_first_name, "Companion's First Name")
        plus_one_name_field(member_reply, field_prefix, :plus_one_last_name, "Companion's Last Name")
      end
    end
  end

  def plus_one_name_field(member_reply, field_prefix, attribute, label)
    input_id = "rsvp-group-member-#{member_reply.guest.id}-#{attribute.to_s.dasherize}"

    FormField do
      FormFieldLabel(for: input_id, required: true) { label }
      Input(
        id: input_id,
        type: :text,
        name: "#{field_prefix}[#{attribute}]",
        value: member_reply.public_send(attribute).to_s,
        autocomplete: "off"
      )
      FormFieldError { member_reply.errors[attribute].first }
    end
  end

  def render_replied_members
    div(class: "space-y-2") do
      p(class: "text-sm font-medium") { "Already replied" }
      ul(class: "divide-y divide-border rounded-md border border-border text-sm") do
        @reply.replied_members.each do |member|
          li(class: "space-y-1 px-4 py-2") do
            div(class: "flex items-center justify-between gap-3") do
              span(class: "break-words") { member.full_name }
              span(class: "text-muted-foreground") { member.rsvp_attending? ? "Attending" : "Not attending" }
            end
            render_accompanying_plus_one(member)
          end
        end
      end
    end
  end

  def render_accompanying_plus_one(member)
    return unless member.plus_one&.rsvp_attending?

    div(class: "flex items-center justify-between gap-3 pl-4 text-muted-foreground") do
      span(class: "break-words") { member.plus_one_full_name }
      span { "Companion" }
    end
  end

  def render_contact_field
    FormField do
      FormFieldLabel(for: "rsvp_group_reply_email") { "Your Email Address" }
      Input(
        id: "rsvp_group_reply_email",
        type: :text,
        inputmode: "email",
        autocapitalize: "none",
        name: "rsvp_group_reply[email]",
        value: @reply.email.to_s,
        autocomplete: "email"
      )
      FormFieldError { @reply.leader_reply.errors[:email].first }
    end
  end
end
