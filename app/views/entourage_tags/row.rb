# frozen_string_literal: true

class Views::EntourageTags::Row < Views::Base
  def self.dom_id(entourage_tag) = "entourage-tag-row-#{entourage_tag.id}"

  def initialize(entourage_tag:)
    @entourage_tag = entourage_tag
  end

  def view_template
    TableRow(id: self.class.dom_id(@entourage_tag)) do
      TableCell { render Views::Shared::EntourageTagBadge.new(entourage_tag: @entourage_tag) }
      TableCell { "#{guests_count} #{"guest".pluralize(guests_count)}" }
      TableCell(class: "text-right") do
        next if limited_access?

        div(class: "flex items-center justify-end gap-2") do
          render Views::Shared::DialogFrame.new(
            frame_id:    Views::EntourageTags::ColorForm.frame_id(@entourage_tag),
            src:         edit_entourage_tag_color_path(@entourage_tag),
            title:       "Tag Color",
            description: "Pick black, white or a color from the event's theme palette."
          ) do
            DialogTrigger do
              Tooltip do
                TooltipTrigger do
                  Button(variant: :ghost, size: :sm, icon: true, aria: { label: "Color" }) do
                    heroicon "paint-brush", variant: :outline, options: { class: "size-4" }
                  end
                end
                TooltipContent { "Color" }
              end
            end
          end

          render Views::Shared::SheetFrame.new(
            frame_id: Views::EntourageTags::Form.frame_id(@entourage_tag),
            src:      edit_entourage_tag_path(@entourage_tag),
            title:    "Edit Entourage Tag"
          ) do
            SheetTrigger do
              Tooltip do
                TooltipTrigger do
                  Button(variant: :ghost, size: :sm, icon: true, aria: { label: "Edit" }) do
                    heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
                  end
                end
                TooltipContent { "Edit" }
              end
            end
          end

          AlertDialog do
            AlertDialogTrigger do
              Tooltip do
                TooltipTrigger do
                  Button(variant: :ghost, size: :sm, icon: true, class: "text-destructive hover:text-destructive", aria: { label: "Delete" }) do
                    heroicon "trash", variant: :outline, options: { class: "size-4" }
                  end
                end
                TooltipContent { "Delete" }
              end
            end
            AlertDialogContent do
              AlertDialogHeader do
                AlertDialogTitle { "Delete entourage tag?" }
                AlertDialogDescription { delete_warning }
              end
              AlertDialogFooter do
                AlertDialogCancel(size: :sm) { "Cancel" }
                Form(action: entourage_tag_path(@entourage_tag), method: :post,
                     data: { action: "turbo:submit-end->ruby-ui--alert-dialog#dismiss" }) do
                  input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
                  input(type: :hidden, name: "_method", value: "delete")
                  Button(type: :submit, variant: :destructive, size: :sm) { "Delete" }
                end
              end
            end
          end
        end
      end
    end
  end

  private

  def guests_count
    @guests_count ||= @entourage_tag.guests.size
  end

  def delete_warning
    warning = "This will permanently delete \"#{@entourage_tag.name}\"."
    warning += " #{guests_count} #{"guest".pluralize(guests_count)} will lose this tag." if guests_count.positive?
    warning + " This action cannot be undone."
  end
end
