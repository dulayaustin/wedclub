# frozen_string_literal: true

class Views::ChecklistItems::Form < Views::Base
  ADD_ID_PREFIX   = "checklist-item-form"
  GROUP_ID_PREFIX = "#{ADD_ID_PREFIX}-group-"

  def self.dom_id(checklist:, checklist_item:)
    return "checklist-item-edit-form-#{checklist_item.id}" if checklist_item.persisted?

    "#{ADD_ID_PREFIX}-#{checklist.id}"
  end

  def self.group_dom_id(checklist_group) = "#{GROUP_ID_PREFIX}#{checklist_group.id}"

  def self.frame_id(checklist:, checklist_item:) = "#{dom_id(checklist: checklist, checklist_item: checklist_item)}-frame"

  def self.group_frame_id(checklist_group) = "#{group_dom_id(checklist_group)}-frame"

  def self.group_scoped?(form_id) = form_id.start_with?(GROUP_ID_PREFIX)

  def self.add_form_id?(form_id) = form_id.start_with?(ADD_ID_PREFIX)

  def initialize(checklist:, checklist_item:, sheet_mode: false, form_id: nil, hide_group: false)
    @checklist = checklist
    @item = checklist_item
    @sheet_mode = sheet_mode
    @form_id = form_id
    @hide_group = hide_group
  end

  def view_template
    form_attrs = { action: form_url, method: :post, class: "space-y-4" }
    form_attrs[:id] = @form_id if @form_id
    form_attrs[:data] = { controller: "turbo-sheet", action: "turbo:submit-end->turbo-sheet#closeOnSuccess" } if @sheet_mode
    Form(**form_attrs) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch") if @item.persisted?
      input(type: :hidden, name: "form_id", value: @form_id) if @sheet_mode && @form_id

      FormField do
        FormFieldLabel(for: "checklist_item_content", required: true) { "Item" }
        Textarea(
          id: "checklist_item_content",
          name: "checklist_item[content]",
          rows: 2,
          placeholder: "e.g. Bring the wedding rings",
          required: true
        ) { @item.content.to_s }
        FormFieldError { @item.errors[:content].first }
      end

      if @hide_group
        input(type: :hidden, name: "checklist_item[checklist_group_id]", value: @item.checklist_group_id.to_s)
      else
        FormField do
          FormFieldLabel { "Group" }
          Select do
            SelectInput(name: "checklist_item[checklist_group_id]", value: @item.checklist_group_id.to_s, id: "checklist_item_group")
            SelectTrigger do
              SelectValue(placeholder: "No group", id: "checklist_item_group") { @item.checklist_group&.name }
            end
            SelectContent(outlet_id: "checklist_item_group") do
              SelectGroup do
                SelectItem(value: "") { "No group" }
                @checklist.checklist_groups.each do |group|
                  SelectItem(value: group.id.to_s) { group.name }
                end
              end
            end
          end
          FormFieldError { @item.errors[:checklist_group].first }
        end
      end

      div(class: "grid grid-cols-2 gap-4") do
        FormField do
          FormFieldLabel(for: "checklist_item_due_date") { "Due date" }
          Input(
            id: "checklist_item_due_date",
            type: :date,
            name: "checklist_item[due_date]",
            value: @item.due_date&.to_s
          )
          FormFieldError { @item.errors[:due_date].first }
        end

        FormField do
          FormFieldLabel(for: "checklist_item_assigned_to") { "Assigned to" }
          Input(
            id: "checklist_item_assigned_to",
            type: :text,
            name: "checklist_item[assigned_to]",
            value: @item.assigned_to.to_s,
            placeholder: "e.g. Maid of honor"
          )
          FormFieldError { @item.errors[:assigned_to].first }
        end
      end

      FormField do
        FormFieldLabel(for: "checklist_item_notes") { "Notes" }
        Textarea(
          id: "checklist_item_notes",
          name: "checklist_item[notes]",
          rows: 3,
          placeholder: "Anything else worth remembering about this item"
        ) { @item.notes.to_s }
        FormFieldError { @item.errors[:notes].first }
      end

      Button(type: :submit, variant: :primary, class: "w-full") { submit_label }
    end
  end

  private

  def form_url     = @item.persisted? ? checklist_item_path(@item) : checklist_checklist_items_path(@checklist)
  def submit_label = @item.persisted? ? "Update Item" : "Add Item"
end
