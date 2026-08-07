# frozen_string_literal: true

class Views::Shared::ContractAttachment < Views::Base
  def self.dom_id(form_id) = "#{form_id}-attachment"

  def initialize(payable:, parent_param:, form_id:)
    @payable      = payable
    @parent_param = parent_param
    @form_id      = form_id
  end

  def view_template
    div(id: self.class.dom_id(@form_id)) do
      next unless @payable.persisted? && @payable.contracts.attached?

      ul(class: "mb-2 space-y-1") do
        @payable.contracts.attachments.each do |att|
          next unless att.blob&.persisted?

          li(class: "flex items-center gap-2 text-sm text-muted-foreground") do
            a(
              href:   rails_blob_path(att, disposition: :attachment),
              target: "_blank",
              class:  "underline hover:text-foreground truncate"
            ) { att.filename.to_s }
            render_remove_dialog(att)
          end
        end
      end
    end
  end

  private

  def render_remove_dialog(att)
    AlertDialog do
      AlertDialogTrigger do
        Tooltip do
          TooltipTrigger do
            Button(variant: :ghost, size: :sm, icon: true, class: "text-destructive hover:text-destructive shrink-0", aria: { label: "Remove file" }) do
              heroicon "x-mark", variant: :outline, options: { class: "size-4" }
            end
          end
          TooltipContent { "Remove File" }
        end
      end
      AlertDialogContent do
        AlertDialogHeader do
          AlertDialogTitle { "Remove file?" }
          AlertDialogDescription do
            plain %(This will permanently remove "#{att.filename}" from the contracts.)
          end
        end
        AlertDialogFooter do
          AlertDialogCancel(size: :sm) { "Cancel" }
          Form(
            action: remove_path(att),
            method: :post,
            data:   { action: "turbo:submit-end->ruby-ui--alert-dialog#dismiss" }
          ) do
            input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
            input(type: :hidden, name: "_method", value: "delete")
            Button(type: :submit, variant: :destructive, size: :sm) { "Remove" }
          end
        end
      end
    end
  end

  def remove_path(att)
    send("#{@parent_param}_contract_path", @payable, att.id, form_id: @form_id)
  end
end
