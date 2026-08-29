# frozen_string_literal: true

class Views::ChecklistItems::Row < Views::Base
  def initialize(checklist_item:)
    @item = checklist_item
  end

  def view_template
    AccordionItem(id: "checklist-item-#{@item.id}", data: { id: @item.id }, class: "border-b-0 bg-background") do
      div(class: "flex items-start gap-3 p-3") do
        render_drag_handle
        render_toggle
        div(class: "min-w-0 flex-1") do
          p(class: content_classes) { @item.content }
          if @item.due_date || @item.assigned_to.present?
            div(class: "mt-1 flex flex-wrap items-center gap-2") do
              if @item.due_date
                Badge(variant: :outline) { "Due #{format_event_date(@item.due_date, zone: @item.time_zone)}" }
              end
              if @item.assigned_to.present?
                Badge(variant: :secondary) { @item.assigned_to }
              end
            end
          end
        end
        render_actions
      end
      render_notes if @item.notes.present?
    end
  end

  private

  # Dragging is scoped to this handle so the checkbox and buttons stay clickable.
  def render_drag_handle
    span(
      data: { sortable_handle: "" },
      aria: { label: "Reorder item" },
      class: "shrink-0 pt-0.5 cursor-grab active:cursor-grabbing text-muted-foreground touch-none"
    ) do
      heroicon "bars-3", variant: :outline, options: { class: "size-4" }
    end
  end

  def render_toggle
    Form(action: checklist_item_path(@item), method: :post, class: "shrink-0 pt-0.5",
         data: { controller: "auto-submit" }) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")
      input(type: :hidden, name: "checklist_item[done]", value: "0")
      input(
        type: "checkbox",
        name: "checklist_item[done]",
        value: "1",
        checked: @item.done,
        aria: { label: "Mark done" },
        data: { action: "change->auto-submit#submit" },
        class: [
          "peer h-4 w-4 shrink-0 cursor-pointer rounded-sm border-input ring-offset-background accent-primary",
          "checked:bg-primary checked:border-primary",
          "focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
        ]
      )
    end
  end

  def render_notes_trigger
    Tooltip do
      TooltipTrigger do
        AccordionTrigger(
          class: "w-auto flex-none cursor-pointer gap-1 rounded-md px-2 py-1 text-muted-foreground hover:bg-accent hover:text-accent-foreground hover:no-underline",
          aria:  { label: "Notes" }
        ) do
          heroicon "document-text", variant: :outline, options: { class: "size-4" }
          AccordionIcon(class: "opacity-50 size-3.5")
        end
      end
      TooltipContent { "Notes" }
    end
  end

  def render_notes
    AccordionContent do
      div(class: "pb-3 pl-17 pr-3") do
        p(class: "whitespace-pre-line break-words text-sm text-muted-foreground") { @item.notes }
      end
    end
  end

  def render_actions
    div(class: "flex shrink-0 items-center gap-1") do
      render_notes_trigger if @item.notes.present?

      render Views::Shared::SheetFrame.new(
        frame_id: Views::ChecklistItems::Form.frame_id(checklist: @item.checklist, checklist_item: @item),
        src:      edit_checklist_item_path(@item),
        title:    "Edit Item"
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
            AlertDialogTitle { "Delete item?" }
            AlertDialogDescription { "This will permanently delete this item. This action cannot be undone." }
          end
          AlertDialogFooter do
            AlertDialogCancel(size: :sm) { "Cancel" }
            Form(action: checklist_item_path(@item), method: :post,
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

  def content_classes
    base = "text-sm break-words"
    @item.done ? "#{base} line-through text-muted-foreground" : base
  end
end
