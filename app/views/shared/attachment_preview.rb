# frozen_string_literal: true

class Views::Shared::AttachmentPreview < Views::Base
  include Phlex::Rails::Helpers::NumberToHumanSize

  PDF_CONTENT_TYPES = %w[
    application/pdf
    application/x-pdf
    application/acrobat
    text/pdf
    text/x-pdf
  ].freeze

  ACTION_LINK_CLASSES = "flex max-w-full items-center gap-1.5 text-muted-foreground hover:text-foreground"

  def initialize(attachment:, label: nil, downloadable: true)
    @attachment   = attachment
    @label        = label
    @downloadable = downloadable
  end

  def view_template
    div(class: "min-w-0") do
      if @label.present?
        p(class: "text-base font-semibold mb-1") { @label }
      end
      render_blob(@attachment)
    end
  end

  private

  def render_blob(blob)
    if blob.content_type&.start_with?("image/")
      render_image(blob)
    elsif pdf?(blob)
      render_pdf(blob)
    else
      render_file_card(blob)
    end
  end

  def pdf?(blob)
    return true if PDF_CONTENT_TYPES.include?(normalized_content_type(blob))

    File.extname(blob.filename.to_s).casecmp?(".pdf")
  end

  def normalized_content_type(blob)
    blob.content_type.to_s.split(";").first.to_s.strip.downcase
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
    div(class: "space-y-1", data: { controller: "pdf-preview" }) do
      iframe(
        src:   rails_blob_path(blob, disposition: :inline),
        title: "Preview of #{blob.filename}",
        class: "w-full h-96 rounded-md border bg-muted",
        data:  {
          pdf_preview_target: "viewer",
          action:             "error->pdf-preview#viewerFailed"
        }
      )
      div(class: "hidden space-y-1", data: { pdf_preview_target: "fallback" }) do
        a(
          href:   rails_blob_path(blob, disposition: :inline),
          target: "_blank",
          rel:    "noopener",
          class:  "block"
        ) { render_file_card_body(blob) }
        p(class: "text-xs text-muted-foreground") { "Inline preview is not available on this device." }
      end
      render_pdf_actions(blob)
    end
  end

  def render_pdf_actions(blob)
    div(class: "flex flex-wrap items-center gap-x-4 gap-y-1") do
      render_open_link(blob)
      render_download_link(blob) if @downloadable
    end
  end

  def render_open_link(blob)
    a(
      href:   rails_blob_path(blob, disposition: :inline),
      target: "_blank",
      rel:    "noopener",
      title:  "Open #{blob.filename} in a new tab",
      aria:   { label: "Open #{blob.filename} in a new tab" },
      class:  ACTION_LINK_CLASSES
    ) do
      heroicon "arrow-top-right-on-square", variant: :outline, options: { class: "size-5 shrink-0" }
      span(class: "truncate") { "Open #{blob.filename}" }
    end
  end

  def render_download_link(blob)
    a(
      href:   rails_blob_path(blob, disposition: :attachment),
      target: "_blank",
      title:  "Download #{blob.filename}",
      aria:   { label: "Download #{blob.filename}" },
      class:  ACTION_LINK_CLASSES
    ) do
      heroicon "arrow-down-tray", variant: :outline, options: { class: "size-5 shrink-0" }
      span(class: "truncate") { "Download #{blob.filename}" }
    end
  end

  def render_file_card(blob)
    if @downloadable
      a(
        href:   rails_blob_path(blob, disposition: :attachment),
        target: "_blank",
        class:  "block"
      ) { render_file_card_body(blob) }
    else
      render_file_card_body(blob)
    end
  end

  def render_file_card_body(blob)
    Card(class: "flex items-center gap-3 p-3 shadow-none hover:bg-muted/50") do
      span(class: "shrink-0 text-muted-foreground") { "📄" }
      div(class: "min-w-0") do
        p(class: "truncate text-sm font-medium", title: blob.filename.to_s) { blob.filename.to_s }
        p(class: "text-xs text-muted-foreground") { number_to_human_size(blob.byte_size) }
      end
    end
  end
end
