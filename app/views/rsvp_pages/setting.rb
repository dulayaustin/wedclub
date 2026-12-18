# frozen_string_literal: true

class Views::RsvpPages::Setting < Views::Base
  TIME_LEAD_LABELS = { ceremony_time_lead_minutes: "Ceremony", reception_time_lead_minutes: "Reception" }.freeze
  ATTRIBUTES = [ :enabled, :closes_on, :collects_contact_details, *TIME_LEAD_LABELS.keys, :slug ].freeze

  def self.dom_id(attribute) = "rsvp-page-setting-#{attribute.to_s.dasherize}"

  def initialize(rsvp_page:, attribute:)
    @rsvp_page = rsvp_page
    @attribute = attribute.to_sym
  end

  def view_template
    Form(id: self.class.dom_id(@attribute), action: rsvp_page_path, method: :post, data: { controller: "inline-save" }) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")
      render_setting
    end
  end

  private

  def render_setting
    case @attribute
    when :enabled then render_enabled_field
    when :closes_on then render_closes_on_field
    when :collects_contact_details then render_contact_details_field
    when :slug then render_slug_field
    else render_time_lead_field
    end
  end

  def render_enabled_field
    FormField do
      div(class: "flex items-center justify-between gap-4") do
        FormFieldLabel(for: "rsvp_page_enabled") { "Accept RSVPs Online" }
        Switch(
          id: "rsvp_page_enabled",
          name: "rsvp_page[enabled]",
          checked: @rsvp_page.enabled?,
          disabled: @rsvp_page.event_day_reached?,
          data: { action: "change->inline-save#save" }
        )
      end
      FormFieldHint { enabled_hint }
      FormFieldError { @rsvp_page.errors[:enabled].first }
    end
  end

  def enabled_hint
    return "Your event day has come, so online RSVPs are closed for good." if @rsvp_page.event_day_reached?

    "Anyone with the link can search for a name on your guest list and reply for that guest. Only booked venues are shown."
  end

  def render_closes_on_field
    FormField do
      FormFieldLabel(for: "rsvp_page_closes_on") { "Closing Date" }
      Input(
        id: "rsvp_page_closes_on",
        type: :date,
        name: "rsvp_page[closes_on]",
        value: @rsvp_page.closes_on&.iso8601,
        data: { action: "change->inline-save#saveLater blur->inline-save#savePending keydown.enter->inline-save#commit:prevent" }
      )
      FormFieldHint do
        "Guests can reply until the end of this day, then the RSVP page switches off on its own. " \
          "Leave it blank to keep the page open until you switch it off."
      end
      FormFieldError { @rsvp_page.errors[:closes_on].first }
    end
  end

  def render_contact_details_field
    FormField do
      div(class: "flex items-center justify-between gap-4") do
        FormFieldLabel(for: "rsvp_page_collects_contact_details") { "Ask for Email and Phone" }
        Switch(
          id: "rsvp_page_collects_contact_details",
          name: "rsvp_page[collects_contact_details]",
          checked: @rsvp_page.collects_contact_details?,
          data: { action: "change->inline-save#save" }
        )
      end
      FormFieldHint do
        "Guests can add an email and phone number when they reply. Both stay optional for them. " \
          "This helps you contact your guests."
      end
      FormFieldError { @rsvp_page.errors[:collects_contact_details].first }
    end
  end

  def render_time_lead_field
    label_id = "rsvp_page_#{@attribute}_label"

    FormField do
      div(class: "flex flex-wrap items-center justify-between gap-2") do
        span(id: label_id, class: "text-sm text-muted-foreground") { TIME_LEAD_LABELS.fetch(@attribute) }
        ToggleGroup(
          type: :single,
          name: "rsvp_page[#{@attribute}]",
          value: @rsvp_page.public_send(@attribute),
          variant: :outline,
          size: :sm,
          spacing: 0,
          aria: { labelledby: label_id },
          data: { action: "click->inline-save#save" }
        ) do |group|
          RsvpPage::TIME_LEAD_OPTIONS.each do |minutes, option_label|
            group.ToggleGroupItem(value: minutes) { option_label }
          end
        end
      end
      FormFieldError { @rsvp_page.errors[@attribute].first }
    end
  end

  def render_slug_field
    slug_unlocked = @rsvp_page.errors[:slug].any?

    FormField do
      FormFieldLabel(for: "rsvp_page_slug") { "Page Link" }
      div(class: "relative", data: { controller: "field-lock", field_lock_name_value: "page link" }) do
        Input(
          id: "rsvp_page_slug",
          type: :text,
          name: "rsvp_page[slug]",
          value: @rsvp_page.slug,
          disabled: !slug_unlocked,
          maxlength: RsvpPage::MAXIMUM_SLUG_LENGTH,
          autocapitalize: "none",
          autocomplete: "off",
          spellcheck: "false",
          class: "pr-10",
          data: { field_lock_target: "input", action: "change->inline-save#save keydown.enter->inline-save#commit:prevent" }
        )
        render_slug_lock_toggle(slug_unlocked)
      end
      FormFieldHint do
        "Unlock to change it. Changing this breaks any link you have already shared. " \
          "Leave it blank to use your hashtag or event name and date."
      end
      FormFieldError { @rsvp_page.errors[:slug].first }
    end
  end

  def render_slug_lock_toggle(unlocked)
    button(
      type: :button,
      class: "absolute inset-y-0 right-0 flex w-10 cursor-pointer items-center justify-center rounded-r-md text-muted-foreground hover:text-foreground focus-visible:outline-2 focus-visible:outline-ring",
      aria: { label: unlocked ? "Lock page link" : "Unlock page link", pressed: unlocked.to_s },
      data: { field_lock_target: "toggle", action: "field-lock#toggle" }
    ) do
      span(class: ("hidden" if unlocked), data: { field_lock_target: "lockedIcon" }) do
        heroicon "lock-closed", variant: :outline, options: { class: "size-4" }
      end
      span(class: ("hidden" unless unlocked), data: { field_lock_target: "unlockedIcon" }) do
        heroicon "lock-open", variant: :outline, options: { class: "size-4" }
      end
    end
  end
end
