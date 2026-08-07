# frozen_string_literal: true

class Views::Shared::ContractAttachment < Views::Base
  def self.dom_id(form_id) = "#{form_id}-attachment"

  def initialize(payable:, form_id:)
    @payable = payable
    @form_id = form_id
  end

  def view_template
    div(id: self.class.dom_id(@form_id)) do
      if @payable.persisted? && @payable.contract.attached? && @payable.contract.blob&.persisted?
        div(class: "mb-2 text-sm text-muted-foreground") do
          a(
            href:   rails_blob_path(@payable.contract, disposition: :attachment),
            target: "_blank",
            class:  "underline hover:text-foreground"
          ) { @payable.contract.filename.to_s }
          span(class: "ml-2 text-xs") { "(replace below)" }
        end
      end
    end
  end
end
