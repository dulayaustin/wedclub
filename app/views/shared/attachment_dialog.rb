# frozen_string_literal: true

class Views::Shared::AttachmentDialog < Views::Base
  TRIGGER_CLASSES = "block h-auto w-full truncate p-0 text-left underline text-muted-foreground hover:text-foreground"

  def initialize(attachment:, wrapper_class: nil, trigger_class: nil)
    @attachment    = attachment
    @wrapper_class = wrapper_class
    @trigger_class = trigger_class
  end

  def view_template
    Dialog(class: @wrapper_class) do
      DialogTrigger(class: "block min-w-0") do
        Button(
          type:    :button,
          variant: :link,
          title:   filename,
          class:   [ TRIGGER_CLASSES, @trigger_class ]
        ) { filename }
      end
      DialogContent(size: :lg) do
        DialogHeader { DialogTitle(class: "truncate", title: filename) { filename } }
        DialogMiddle do
          render Views::Shared::LazyDialogBody.new do
            render Views::Shared::AttachmentPreview.new(attachment: @attachment, downloadable: false)
          end
        end
        DialogFooter do
          Button(variant: :outline, size: :sm, data: { action: "click->ruby-ui--dialog#dismiss" }) { "Close" }
          Link(
            href:    rails_blob_path(@attachment, disposition: :attachment),
            variant: :primary,
            size:    :sm,
            target:  "_blank",
            class:   "gap-1.5",
            title:   "Download #{filename}"
          ) do
            heroicon "arrow-down-tray", variant: :outline, options: { class: "size-4 shrink-0" }
            plain "Download"
          end
        end
      end
    end
  end

  private

  def filename
    @filename ||= @attachment.filename.to_s
  end
end
