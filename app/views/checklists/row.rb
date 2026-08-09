# frozen_string_literal: true

class Views::Checklists::Row < Views::Base
  def self.dom_id(checklist) = "checklist-row-#{checklist.id}"

  def initialize(checklist:)
    @checklist = checklist
  end

  def view_template
    TableRow(
      id:    self.class.dom_id(@checklist),
      class: "cursor-pointer",
      data:  {
        controller:         "row-link",
        action:             "click->row-link#navigate",
        row_link_url_value: checklist_path(@checklist)
      }
    ) do
      TableCell do
        Link(
          href:    checklist_path(@checklist),
          variant: :ghost,
          class:   "font-medium px-0 md:px-4 whitespace-normal md:whitespace-nowrap text-left"
        ) { @checklist.name }
      end
      TableCell do
        div(class: "flex items-center gap-2") do
          render Views::Checklists::ProgressBar.new(percent: percent, css: "w-24")
          Text(size: "1", weight: "muted") { "#{done_count}/#{total_count}" }
        end
      end
      TableCell(class: "text-right") do
        div(class: "flex items-center justify-end gap-1 md:flex-nowrap md:gap-2") do
          Sheet do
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
            SheetContent(side: :right, class: "sm:max-w-lg") do
              SheetHeader do
                SheetTitle { "Edit Checklist" }
              end
              SheetMiddle do
                render Views::Checklists::Form.new(
                  checklist: @checklist,
                  sheet_mode: true,
                  form_id: Views::Checklists::Form.dom_id(@checklist)
                )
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
                AlertDialogTitle { "Delete checklist?" }
                AlertDialogDescription { delete_warning }
              end
              AlertDialogFooter do
                AlertDialogCancel(size: :sm) { "Cancel" }
                Form(action: checklist_path(@checklist), method: :post,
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

  def items
    @items ||= @checklist.checklist_items.to_a
  end

  def total_count = items.size
  def done_count  = items.count(&:done)
  def percent     = total_count.zero? ? 0 : (done_count.to_f / total_count * 100).round

  def delete_warning
    warning = "This will permanently delete \"#{@checklist.name}\""
    warning += " and its #{total_count} #{"item".pluralize(total_count)}" if total_count.positive?
    warning + ". This action cannot be undone."
  end
end
