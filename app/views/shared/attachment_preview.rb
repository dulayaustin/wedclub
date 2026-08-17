# frozen_string_literal: true

class Views::Shared::AttachmentPreview < Views::Base
  include Phlex::Rails::Helpers::NumberToHumanSize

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
      if @downloadable
        a(
          href:   rails_blob_path(blob, disposition: :attachment),
          target: "_blank",
          title:  "Download #{blob.filename}",
          aria:   { label: "Download #{blob.filename}" },
          class:  "flex max-w-full items-center gap-1.5 text-muted-foreground hover:text-foreground"
        ) do
          heroicon "arrow-down-tray", variant: :outline, options: { class: "size-5 shrink-0" }
          span(class: "truncate") { "Download #{blob.filename}" }
        end
      end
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
