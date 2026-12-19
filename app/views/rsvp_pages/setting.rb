# frozen_string_literal: true

class Views::RsvpPages::Setting < Views::Base
  TIME_LEAD_LABELS = { ceremony_time_lead_minutes: "Ceremony", reception_time_lead_minutes: "Reception" }.freeze
  TIME_LEAD_ROLES = { ceremony_time_lead_minutes: "ceremony", reception_time_lead_minutes: "reception" }.freeze
  SHOWN_TIME_FORMAT = "%-l:%M %p"
  ATTRIBUTES = [ :slug, :enabled, :closes_on, :collects_contact_details, *TIME_LEAD_LABELS.keys ].freeze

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
      div(
        class: "flex items-center justify-between gap-4",
        data: { controller: "carry-field", carry_field_source_id_value: "rsvp_page_slug" }
      ) do
        input(type: :hidden, name: "rsvp_page[slug]", disabled: true, data: { carry_field_target: "carried" })
        FormFieldLabel(for: "rsvp_page_enabled") { "Accept RSVPs Online" }
        Switch(
          id: "rsvp_page_enabled",
          name: "rsvp_page[enabled]",
          checked: @rsvp_page.enabled?,
          disabled: @rsvp_page.event_day_reached?,
          data: { action: "change->carry-field#carry change->inline-save#save" }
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
        FormFieldLabel(for: "rsvp_page_collects_contact_details") { "Ask for Email" }
        Switch(
          id: "rsvp_page_collects_contact_details",
          name: "rsvp_page[collects_contact_details]",
          checked: @rsvp_page.collects_contact_details?,
          data: { action: "change->inline-save#save" }
        )
      end
      FormFieldHint do
        "Guests can add an email address when they reply. It stays optional for them. " \
          "This helps you contact your guests."
      end
      FormFieldError { @rsvp_page.errors[:collects_contact_details].first }
    end
  end

  def render_time_lead_field
    label_id = "rsvp_page_#{@attribute}_label"
    venue = @rsvp_page.booked_venue(TIME_LEAD_ROLES.fetch(@attribute))
    venue = nil unless venue&.start_at

    FormField do
      div(class: "flex flex-wrap items-center justify-between gap-2", data: { controller: "time-lead-preview" }) do
        span(id: label_id, class: "text-sm text-muted-foreground") do
          plain TIME_LEAD_LABELS.fetch(@attribute)
          render_shown_time(venue) if venue
        end
        ToggleGroup(
          type: :single,
          name: "rsvp_page[#{@attribute}]",
          value: @rsvp_page.public_send(@attribute),
          variant: :outline,
          size: :sm,
          spacing: 0,
          aria: { labelledby: label_id },
          data: { action: "click->inline-save#save click->time-lead-preview#show" }
        ) do |group|
          RsvpPage::TIME_LEAD_OPTIONS.each do |minutes, option_label|
            group.ToggleGroupItem(value: minutes, data: ({ shown_time: shown_time(venue, minutes) } if venue)) { option_label }
          end
        end
      end
      FormFieldError { @rsvp_page.errors[@attribute].first }
    end
  end

  def render_shown_time(venue)
    plain " – "
    span(class: "font-medium text-foreground", data: { time_lead_preview_target: "output" }) do
      shown_time(venue, @rsvp_page.public_send(@attribute))
    end
  end

  def shown_time(venue, minutes)
    format_event_datetime(venue.start_at - minutes.to_i.minutes, zone: @rsvp_page.event.time_zone, format: SHOWN_TIME_FORMAT)
  end

  def render_slug_field
    slug_locked_while_open = @rsvp_page.enabled_in_database
    slug_unlocked = !slug_locked_while_open && @rsvp_page.errors[:slug].any?

    FormField do
      FormFieldLabel(for: "rsvp_page_slug") { "Page Link" }
      div(class: "relative", data: ({ controller: "field-lock", field_lock_name_value: "page link" } unless slug_locked_while_open)) do
        Input(
          id: "rsvp_page_slug",
          type: :text,
          name: "rsvp_page[slug]",
          value: slug_locked_while_open ? @rsvp_page.slug_in_database : @rsvp_page.slug,
          placeholder: (@rsvp_page.suggested_slug if @rsvp_page.slug.blank?),
          disabled: !slug_unlocked,
          maxlength: RsvpPage::MAXIMUM_SLUG_LENGTH,
          autocapitalize: "none",
          autocomplete: "off",
          spellcheck: "false",
          class: "pr-10",
          data: { field_lock_target: "input", action: "change->inline-save#save keydown.enter->inline-save#commit:prevent" }
        )
        slug_locked_while_open ? render_slug_open_lock : render_slug_lock_toggle(slug_unlocked)
      end
      FormFieldHint { slug_hint(slug_locked_while_open) }
      FormFieldError { @rsvp_page.errors[:slug].first }
    end
  end

  def slug_hint(locked_while_open)
    return "Online RSVPs are on, so the link stays as shared. Switch them off to change it." if locked_while_open

    "Unlock to change it. Changing this breaks any link you have already shared. " \
      "Leave it blank to use your hashtag or event name and date."
  end

  def render_slug_open_lock
    span(
      class: "absolute inset-y-0 right-0 flex w-10 items-center justify-center text-muted-foreground",
      title: "Switch off online RSVPs to change the page link"
    ) do
      heroicon "lock-closed", variant: :outline, options: { class: "size-4" }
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
