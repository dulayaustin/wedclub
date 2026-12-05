# frozen_string_literal: true

class Views::EntourageTags::ColorPreview < Views::Base
  def self.dom_id(entourage_tag) = "entourage-tag-color-preview-#{entourage_tag.id}"

  def initialize(entourage_tag:)
    @entourage_tag = entourage_tag
  end

  def view_template
    div(id: self.class.dom_id(@entourage_tag)) do
      render Views::Shared::EntourageTagBadge.new(entourage_tag: @entourage_tag)
    end
  end
end
