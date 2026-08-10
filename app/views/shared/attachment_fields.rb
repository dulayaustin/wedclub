# frozen_string_literal: true

class Views::Shared::AttachmentFields < Views::Base
  LABELS = { contracts: "Contract Files", packages: "" }.freeze

  def self.dom_id(form_id) = "#{form_id}-attachment"

  def initialize(payable:, parent_param:, attachment_name:, form_id:)
    @payable         = payable
    @parent_param    = parent_param
    @attachment_name = attachment_name
    @form_id         = form_id
  end

  def view_template
    div(id: self.class.dom_id(@form_id), class: "space-y-4") do
      FormField do
        FormFieldLabel(for: field_id, class: "cursor-pointer") { label }
        render Views::Shared::AttachmentList.new(
          payable:         @payable,
          parent_param:    @parent_param,
          attachment_name: @attachment_name,
          form_id:         @form_id
        )
        Input(
          id:       field_id,
          type:     :file,
          name:     "#{@parent_param}[#{@attachment_name}][]",
          multiple: true,
          required: !limit_reached?,
          disabled: limit_reached?
        )
        if limit_reached?
          p(class: "text-xs text-muted-foreground") { "Limit reached — remove a file to upload another." }
        end
        FormFieldError { @payable.errors[@attachment_name].first }
      end

      div(data: { attachment_form_target: "progress" }, class: "hidden space-y-1") do
        Progress(value: 0, class: "bg-blue-500/20 [&>*]:bg-blue-500", data: { attachment_form_target: "bar" })
        div(class: "text-right text-xs text-muted-foreground", data: { attachment_form_target: "percent" }) { "0%" }
      end

      Button(
        type:     :submit,
        variant:  :primary,
        class:    "w-full",
        disabled: limit_reached?,
        data:     { attachment_form_target: "submit" }
      ) { "Save" }
    end
  end

  private

  def label = LABELS.fetch(@attachment_name.to_sym, "")

  def limit_reached? = @payable.attachment_limit_reached?(@attachment_name)

  def field_id = "#{@parent_param}_#{@attachment_name}"
end
