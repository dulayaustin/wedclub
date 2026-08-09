# frozen_string_literal: true

class Views::Checklists::Body < Views::Base
  def self.dom_id(checklist) = "checklist-body-#{checklist.id}"

  def initialize(checklist:)
    @checklist = checklist
  end

  def view_template
    div(id: self.class.dom_id(@checklist), class: "space-y-6") do
      render_progress

      if groups.empty? && items.empty?
        render_empty_state
      else
        groups.each { |group| render_group_section(group) }
        render_ungrouped_section
      end
    end
  end

  private

  # `.to_a` caches the loaded target on the proxy, so the per-item edit form each
  # row renders reuses these instead of re-querying.
  def groups = @groups ||= @checklist.checklist_groups.to_a
  def items  = @items ||= @checklist.checklist_items.includes(:checklist_group).to_a

  def items_by_group = @items_by_group ||= items.group_by(&:checklist_group_id)

  def total_count = items.size
  def done_count  = items.count(&:done)
  def percent     = total_count.zero? ? 0 : (done_count.to_f / total_count * 100).round

  def render_progress
    div(class: "space-y-2") do
      div(class: "flex items-center justify-between") do
        Text(size: "2", weight: "muted") { "#{done_count} of #{total_count} done" }
        Text(size: "2", weight: "muted") { "#{percent}%" }
      end
      render Views::Checklists::ProgressBar.new(percent: percent)
    end
  end

  def render_empty_state
    div(class: "rounded-md border border-dashed py-12 text-center text-muted-foreground") do
      heroicon "clipboard-document-check", variant: :outline, options: { class: "size-8 mx-auto mb-2" }
      plain "Nothing here yet. Add a group or an item to get started."
    end
  end

  def render_group_section(group)
    div(id: "checklist-group-#{group.id}", class: "space-y-2") do
      div(class: "flex items-center justify-between") do
        Heading(level: 4) { group.name }
        render_group_actions(group)
      end
      render_items(items_by_group.fetch(group.id, []), group_id: group.id)
    end
  end

  # Rendered even when empty so an item can be dragged back out of a group.
  def render_ungrouped_section
    ungrouped = items_by_group.fetch(nil, [])
    return if ungrouped.empty? && groups.empty?

    div(class: "space-y-2") do
      Heading(level: 4) { "Other" } if groups.any?
      render_items(ungrouped, group_id: nil)
    end
  end

  # The container is unconditional — an empty group still needs to be a drop
  # target, so the placeholder goes inside it rather than replacing it.
  def render_items(list, group_id:)
    div(
      class: "divide-y rounded-md border min-h-14",
      data: {
        controller: "sortable",
        sortable_url_value: reorder_checklist_checklist_items_path(@checklist),
        sortable_group_value: "checklist-#{@checklist.id}-items",
        sortable_group_id_value: group_id
      }
    ) do
      if list.any?
        list.each { |item| render Views::ChecklistItems::Row.new(checklist_item: item) }
      else
        div(data: { sortable_placeholder: "" }, class: "p-3") do
          Text(size: "2", weight: "muted", class: "italic") { "No items here yet. Drag one in or add one." }
        end
      end
    end
  end

  def render_group_actions(group)
    div(class: "flex items-center gap-1") do
      Sheet do
        SheetTrigger do
          Tooltip do
            TooltipTrigger do
              Button(variant: :ghost, size: :sm, icon: true, aria: { label: "Add item to group" }) do
                heroicon "plus", variant: :outline, options: { class: "size-4" }
              end
            end
            TooltipContent { "Add item" }
          end
        end
        SheetContent(side: :right, class: "sm:max-w-lg") do
          SheetHeader do
            SheetTitle { "Add Item to #{group.name}" }
          end
          SheetMiddle do
            render Views::ChecklistItems::Form.new(
              checklist: @checklist,
              checklist_item: ChecklistItem.new(checklist_group: group),
              sheet_mode: true,
              form_id: Views::ChecklistItems::Form.group_dom_id(group),
              hide_group: true
            )
          end
        end
      end

      Sheet do
        SheetTrigger do
          Tooltip do
            TooltipTrigger do
              Button(variant: :ghost, size: :sm, icon: true, aria: { label: "Edit group" }) do
                heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
              end
            end
            TooltipContent { "Edit" }
          end
        end
        SheetContent(side: :right, class: "sm:max-w-lg") do
          SheetHeader do
            SheetTitle { "Edit Group" }
          end
          SheetMiddle do
            render Views::ChecklistGroups::Form.new(
              checklist: @checklist,
              checklist_group: group,
              sheet_mode: true,
              form_id: Views::ChecklistGroups::Form.dom_id(checklist: @checklist, checklist_group: group)
            )
          end
        end
      end

      AlertDialog do
        AlertDialogTrigger do
          Tooltip do
            TooltipTrigger do
              Button(variant: :ghost, size: :sm, icon: true, class: "text-destructive hover:text-destructive", aria: { label: "Delete group" }) do
                heroicon "trash", variant: :outline, options: { class: "size-4" }
              end
            end
            TooltipContent { "Delete" }
          end
        end
        AlertDialogContent do
          AlertDialogHeader do
            AlertDialogTitle { "Delete group?" }
            AlertDialogDescription { "\"#{group.name}\" will be deleted. Its items are kept and moved to Other." }
          end
          AlertDialogFooter do
            AlertDialogCancel(size: :sm) { "Cancel" }
            Form(action: checklist_group_path(group), method: :post,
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
