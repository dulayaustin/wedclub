# frozen_string_literal: true

class Views::Shared::AttachmentList < Views::Base
  def self.dom_id(form_id) = "#{form_id}-attachment"

  def initialize(payable:, parent_param:, attachment_name:, form_id:)
    @payable         = payable
    @parent_param    = parent_param
    @attachment_name = attachment_name
    @form_id         = form_id
  end

  def view_template
    div(id: self.class.dom_id(@form_id)) do
      next unless @payable.persisted? && attachments.attached?

      ul(class: "mb-2 space-y-1") do
        attachments.attachments.each do |attachment|
          next unless attachment.blob&.persisted?

          li(class: "flex items-center gap-2 text-sm text-muted-foreground") do
            render_preview_dialog(attachment)
            render_remove_dialog(attachment)
          end
        end
      end
    end
  end

  private

  def attachments
    @payable.public_send(@attachment_name)
  end

  def render_preview_dialog(attachment)
    Dialog(class: "block min-w-0 flex-1") do
      DialogTrigger(class: "block w-full min-w-0") do
        Button(
          type:    :button,
          variant: :link,
          title:   attachment.filename.to_s,
          class:   "block h-auto w-full truncate p-0 text-left underline text-muted-foreground hover:text-foreground"
        ) { attachment.filename.to_s }
      end
      DialogContent(size: :lg) do
        DialogHeader { DialogTitle(class: "truncate", title: attachment.filename.to_s) { attachment.filename.to_s } }
        DialogMiddle { render Views::Shared::AttachmentPreview.new(attachment: attachment) }
        DialogFooter do
          Button(variant: :outline, size: :sm, data: { action: "click->ruby-ui--dialog#dismiss" }) { "Close" }
        end
      end
    end
  end

  def render_remove_dialog(attachment)
    AlertDialog do
      AlertDialogTrigger do
        Tooltip do
          TooltipTrigger do
            Button(variant: :ghost, size: :sm, icon: true, class: "text-destructive hover:text-destructive shrink-0", aria: { label: "Remove file" }) do
              heroicon "trash", variant: :outline, options: { class: "size-4" }
            end
          end
          TooltipContent { "Remove File" }
        end
      end
      AlertDialogContent do
        AlertDialogHeader do
          AlertDialogTitle { "Remove file?" }
          AlertDialogDescription do
            plain %(This will permanently remove "#{attachment.filename}".)
          end
        end
        AlertDialogFooter do
          AlertDialogCancel(size: :sm) { "Cancel" }
          Form(
            action: remove_path(attachment),
            method: :post,
            class:  "w-full sm:w-auto",
            data:   { action: "turbo:submit-end->ruby-ui--alert-dialog#dismiss" }
          ) do
            input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
            input(type: :hidden, name: "_method", value: "delete")
            Button(type: :submit, variant: :destructive, size: :sm, class: "w-full sm:w-auto") { "Remove" }
          end
        end
      end
    end
  end

  def remove_path(attachment)
    send("#{@parent_param}_#{@attachment_name.to_s.singularize}_path", @payable, attachment.id, form_id: @form_id)
  end
end
