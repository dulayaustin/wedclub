# frozen_string_literal: true

class Views::RsvpPages::Form < Views::Base
  def self.dom_id = "rsvp-page-form"

  def initialize(rsvp_page:, base_url:)
    @rsvp_page = rsvp_page
    @base_url = base_url
  end

  def view_template
    div(id: self.class.dom_id, class: "space-y-6") do
      render_form
      render_share_link if shareable?
    end
  end

  private

  def render_form
    Form(action: rsvp_page_path, method: :post, class: "space-y-4") do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")

      FormField do
        div(class: "flex items-center justify-between gap-4") do
          FormFieldLabel(for: "rsvp_page_enabled") { "Accept RSVPs Online" }
          Switch(id: "rsvp_page_enabled", name: "rsvp_page[enabled]", checked: @rsvp_page.enabled?)
        end
        FormFieldHint { "Anyone with the link can search for a name on your guest list and reply for that guest. Only booked venues are shown." }
        FormFieldError { @rsvp_page.errors[:enabled].first }
      end

      FormField do
        FormFieldLabel(for: "rsvp_page_closes_on") { "Closing Date" }
        Input(id: "rsvp_page_closes_on", type: :date, name: "rsvp_page[closes_on]", value: closes_on_value)
        FormFieldHint do
          "Guests can reply until the end of this day, then the RSVP page switches off on its own. " \
            "Leave it blank to keep the page open until you switch it off."
        end
        FormFieldError { @rsvp_page.errors[:closes_on].first }
      end

      FormField do
        div(class: "flex items-center justify-between gap-4") do
          FormFieldLabel(for: "rsvp_page_collects_contact_details") { "Ask for Email and Phone" }
          Switch(
            id: "rsvp_page_collects_contact_details",
            name: "rsvp_page[collects_contact_details]",
            checked: @rsvp_page.collects_contact_details?
          )
        end
        FormFieldHint do
          "Guests can add an email and phone number when they reply. Both stay optional for them. " \
            "This helps you contact your guests."
        end
        FormFieldError { @rsvp_page.errors[:collects_contact_details].first }
      end

      FormField do
        p(class: "text-sm font-medium") { "Time Shown to Guests" }
        div(class: "space-y-3") do
          time_lead_choice(:ceremony_time_lead_minutes, "Ceremony")
          time_lead_choice(:reception_time_lead_minutes, "Reception")
        end
        FormFieldHint { "Show guests an earlier start time so they arrive before it begins. The end time stays the same." }
      end

      FormField do
        FormFieldLabel(for: "rsvp_page_slug") { "Page Link" }
        Input(
          id: "rsvp_page_slug",
          type: :text,
          name: "rsvp_page[slug]",
          value: @rsvp_page.slug || @rsvp_page.suggested_slug,
          maxlength: RsvpPage::MAXIMUM_SLUG_LENGTH,
          autocapitalize: "none",
          autocomplete: "off",
          spellcheck: "false"
        )
        FormFieldHint { "Changing this breaks any link you have already shared. Leave it blank to use your hashtag or event name and date." }
        FormFieldError { @rsvp_page.errors[:slug].first }
      end

      Button(type: :submit, variant: :primary, class: "w-full") { "Save Changes" }
    end
  end

  def render_share_link
    div(class: "space-y-3 rounded-lg border border-border p-4") do
      p(class: "text-sm font-medium") { "Share this link with your guests" }
      Clipboard(success: "Copied!", error: "Copy failed!", class: "relative") do
        div(class: "flex gap-2") do
          ClipboardSource(class: "min-w-0 flex-1") do
            Input(type: :text, value: share_url, readonly: true, aria: { label: "RSVP link" })
          end
          ClipboardTrigger do
            Button(type: :button, variant: :outline, class: "gap-1.5") do
              heroicon "clipboard-document", variant: :outline, options: { class: "size-4" }
              plain "Copy"
            end
          end
        end
      end
      Link(href: share_url, variant: :outline, target: "_blank", rel: "noopener", class: "w-full gap-1.5") do
        heroicon "arrow-top-right-on-square", variant: :outline, options: { class: "size-4" }
        plain "Open RSVP Page"
      end
    end
  end

  def time_lead_choice(attribute, label)
    label_id = "rsvp_page_#{attribute}_label"

    div(class: "flex flex-wrap items-center justify-between gap-2") do
      span(id: label_id, class: "text-sm text-muted-foreground") { label }
      ToggleGroup(
        type: :single,
        name: "rsvp_page[#{attribute}]",
        value: @rsvp_page.public_send(attribute),
        variant: :outline,
        size: :sm,
        spacing: 0,
        aria: { labelledby: label_id }
      ) do |group|
        RsvpPage::TIME_LEAD_OPTIONS.each do |minutes, option_label|
          group.ToggleGroupItem(value: minutes) { option_label }
        end
      end
    end
    FormFieldError { @rsvp_page.errors[attribute].first }
  end

  def closes_on_value
    return @rsvp_page.suggested_closes_on&.iso8601 if @rsvp_page.new_record? && @rsvp_page.closes_on.nil?

    @rsvp_page.closes_on&.iso8601
  end

  def shareable? = @rsvp_page.enabled? && @rsvp_page.errors.empty?

  def share_url = "#{@base_url}#{rsvp_path(@rsvp_page.slug)}"
end
