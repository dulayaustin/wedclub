# frozen_string_literal: true

class Views::Shared::AttachmentPreview < Views::Base
  include Phlex::Rails::Helpers::NumberToHumanSize

  def initialize(attachment:, label: nil)
    @attachment = attachment
    @label      = label
  end

  def view_template
    div do
      if @label.present?
        p(class: "text-base font-semibold mb-1") { @label }
      end
      render_blob(@attachment)
    end
  end

  private

  def render_blob(blob)
    content_type = blob.content_type

    if content_type&.start_with?("image/")
      render_image(blob)
    elsif content_type == "application/pdf"
      render_pdf(blob)
    else
      render_file_card(blob)
    end
  end

  def render_image(blob)
    div(class: "rounded-md border overflow-hidden inline-block") do
      img(
        src:     rails_blob_path(blob, disposition: :inline),
        alt:     blob.filename.to_s,
        loading: "lazy",
        class:   "max-h-96 w-auto object-contain"
      )
    end
  end

  def render_pdf(blob)
    div(class: "space-y-1") do
      embed(
        src:   rails_blob_path(blob, disposition: :inline),
        type:  "application/pdf",
        class: "w-full h-96 rounded-md border"
      )
      a(
        href:   rails_blob_path(blob, disposition: :attachment),
        target: "_blank",
        aria:   { label: "Download #{blob.filename}" },
        class:  "inline-flex items-center gap-1.5 text-muted-foreground hover:text-foreground"
      ) do
        heroicon "arrow-down-tray", variant: :outline, options: { class: "size-5" }
        plain "Download #{blob.filename}"
      end
    end
  end

  def render_file_card(blob)
    a(
      href:   rails_blob_path(blob, disposition: :attachment),
      target: "_blank",
      class:  "block"
    ) do
      Card(class: "flex items-center gap-3 p-3 shadow-none hover:bg-muted/50") do
        span(class: "text-muted-foreground") { "📄" }
        div do
          p(class: "text-sm font-medium") { blob.filename.to_s }
          p(class: "text-xs text-muted-foreground") { number_to_human_size(blob.byte_size) }
        end
      end
    end
  end
end
