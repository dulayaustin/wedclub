# frozen_string_literal: true

class Views::Guests::EntourageTagsForm < Views::Base
  PLACEMENTS = %w[desktop mobile].freeze

  def self.dom_id(guest, placement) = "guest-#{guest.id}-entourage-tags-#{placement}"

  def self.frame_id(guest, placement) = "#{dom_id(guest, placement)}-frame"

  def self.placement_for(value) = PLACEMENTS.include?(value) ? value : PLACEMENTS.first

  def initialize(guest:, entourage_tags:, placement:)
    @guest = guest
    @entourage_tags = entourage_tags
    @placement = placement
    @selected_ids = guest.entourage_tag_ids
  end

  def view_template
    Form(
      action: guest_entourage_tags_path(@guest, placement: @placement),
      method: :post,
      class:  "w-full min-w-56 basis-full",
      data:   {
        controller:                    "inline-tags",
        inline_tags_display_url_value: guest_entourage_tags_path(@guest, placement: @placement)
      }
    ) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")
      input(type: :hidden, name: "guest[entourage_tag_ids][]", value: "", autocomplete: "off")

      Combobox(name: "guest[entourage_tag_ids][]", multiple: true) do
        ComboboxChips do
          ComboboxChipsInput(placeholder: "Add tag", aria: { label: "Tags" })
        end
        ComboboxContent do
          ComboboxEmpty { "No tag found." }
          ComboboxList do
            @entourage_tags.each do |entourage_tag|
              ComboboxItem(value: entourage_tag.id.to_s, selected: @selected_ids.include?(entourage_tag.id)) { entourage_tag.name }
            end
          end
        end
      end
    end
  end
end
