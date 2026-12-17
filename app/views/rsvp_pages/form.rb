# frozen_string_literal: true

class Views::RsvpPages::Form < Views::Base
  def self.dom_id = "rsvp-page-form"

  def self.frame_id = "#{dom_id}-frame"

  def initialize(event:, base_url:)
    @event = event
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
          FormFieldLabel(for: "event_rsvp_enabled") { "Accept RSVPs Online" }
          Switch(id: "event_rsvp_enabled", name: "event[rsvp_enabled]", checked: @event.rsvp_enabled?)
        end
        FormFieldHint { "Anyone with the link can search for a name on your guest list and reply for that guest." }
        FormFieldError { @event.errors[:rsvp_enabled].first }
      end

      FormField do
        FormFieldLabel(for: "event_rsvp_slug") { "Page Link" }
        Input(
          id: "event_rsvp_slug",
          type: :text,
          name: "event[rsvp_slug]",
          value: @event.rsvp_slug || @event.suggested_rsvp_slug,
          maxlength: Event::MAXIMUM_RSVP_SLUG_LENGTH,
          autocapitalize: "none",
          autocomplete: "off",
          spellcheck: "false"
        )
        FormFieldHint { "Changing this breaks any link you have already shared. Leave it blank to use your hashtag or event name and date." }
        FormFieldError { @event.errors[:rsvp_slug].first }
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

  def shareable? = @event.rsvp_enabled? && @event.errors.empty?

  def share_url = "#{@base_url}#{rsvp_path(@event.rsvp_slug)}"
end
