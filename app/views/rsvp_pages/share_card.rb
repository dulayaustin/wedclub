# frozen_string_literal: true

class Views::RsvpPages::ShareCard < Views::Base
  def self.dom_id = "rsvp-page-share-card"

  def initialize(rsvp_page:, base_url:)
    @rsvp_page = rsvp_page
    @base_url = base_url
  end

  def view_template
    div(id: self.class.dom_id) do
      next unless shareable?

      Card do
        CardHeader do
          CardTitle { "Share this link with your guests" }
          CardDescription do
            "Add it as a button or link on your invitations, such as your Canva designs or a personalized website, " \
              "so guests can reply in one tap."
          end
        end
        CardContent(class: "space-y-3") do
          render_copy_field
          Link(href: share_url, variant: :outline, target: "_blank", rel: "noopener", class: "w-full gap-1.5") do
            heroicon "arrow-top-right-on-square", variant: :outline, options: { class: "size-4" }
            plain "Open RSVP Page"
          end
        end
      end
    end
  end

  private

  def render_copy_field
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
  end

  def shareable? = @rsvp_page.enabled_in_database && saved_slug.present?

  def saved_slug = @rsvp_page.slug_in_database

  def share_url = "#{@base_url}#{rsvp_path(saved_slug)}"
end
